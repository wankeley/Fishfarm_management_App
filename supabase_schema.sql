-- =================================================================
-- SUPABASE DATABASE SCHEMA & STORAGE SETUP FOR FISH FARMING MANAGEMENT
-- =================================================================

-- 1. ENABLE EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 2. PROFILES TABLE (Linked to Supabase Auth)
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL,
    email TEXT UNIQUE NOT NULL,
    phone_number TEXT,
    role TEXT NOT NULL DEFAULT 'FARMER',
    setup_complete BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. PONDS TABLE
CREATE TABLE IF NOT EXISTS public.ponds (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    farmer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    size DOUBLE PRECISION NOT NULL,
    depth DOUBLE PRECISION NOT NULL,
    location TEXT NOT NULL,
    type TEXT NOT NULL DEFAULT 'earthen',
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. FISH STOCKS TABLE
CREATE TABLE IF NOT EXISTS public.fish_stocks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pond_id UUID NOT NULL REFERENCES public.ponds(id) ON DELETE CASCADE,
    species TEXT NOT NULL,
    quantity INT NOT NULL,
    average_weight DOUBLE PRECISION NOT NULL,
    source TEXT NOT NULL,
    cost_per_unit DOUBLE PRECISION NOT NULL,
    date_added TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 5. FEEDING SCHEDULES TABLE
CREATE TABLE IF NOT EXISTS public.feeding_schedules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pond_id UUID NOT NULL REFERENCES public.ponds(id) ON DELETE CASCADE,
    feed_type TEXT NOT NULL,
    schedule_time TEXT NOT NULL,
    quantity DOUBLE PRECISION NOT NULL,
    frequency TEXT NOT NULL,
    notes TEXT,
    active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 6. MAINTENANCE LOGS TABLE
CREATE TABLE IF NOT EXISTS public.maintenance_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pond_id UUID NOT NULL REFERENCES public.ponds(id) ON DELETE CASCADE,
    farmer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    task_name TEXT NOT NULL,
    category TEXT NOT NULL DEFAULT 'Water Quality',
    description TEXT,
    status TEXT NOT NULL DEFAULT 'Pending', -- 'Pending', 'In Progress', 'Completed'
    log_date TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6.5. WATER QUALITY READINGS TABLE
CREATE TABLE IF NOT EXISTS public.water_quality_readings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pond_id UUID NOT NULL REFERENCES public.ponds(id) ON DELETE CASCADE,
    ph DOUBLE PRECISION NOT NULL,
    temperature DOUBLE PRECISION NOT NULL,
    dissolved_oxygen DOUBLE PRECISION NOT NULL,
    ammonia DOUBLE PRECISION,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE public.water_quality_readings ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Farmers and Vets can view water readings" ON public.water_quality_readings
    FOR SELECT USING (EXISTS (SELECT 1 FROM public.ponds WHERE ponds.id = water_quality_readings.pond_id AND ponds.farmer_id = auth.uid()) OR EXISTS (SELECT 1 FROM public.profiles WHERE profiles.id = auth.uid() AND profiles.role IN ('VET', 'ADMIN', 'EXPERT')));
CREATE POLICY "Farmers can insert water readings" ON public.water_quality_readings
    FOR INSERT WITH CHECK (EXISTS (SELECT 1 FROM public.ponds WHERE ponds.id = water_quality_readings.pond_id AND ponds.farmer_id = auth.uid()));


-- 7. CHAT MESSAGES TABLE
CREATE TABLE IF NOT EXISTS public.chat_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sender_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    receiver_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    content TEXT,
    image_url TEXT,
    message_type TEXT NOT NULL DEFAULT 'text', -- 'text' or 'image'
    timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 8. ANNOUNCEMENTS TABLE
CREATE TABLE IF NOT EXISTS public.announcements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    severity TEXT NOT NULL DEFAULT 'medium',
    created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    creator_name TEXT,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =================================================================
-- AUTOMATIC PROFILE CREATION TRIGGER ON SIGNUP
-- =================================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, full_name, email, phone_number, role, setup_complete)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'Farmer'),
        NEW.email,
        NEW.raw_user_meta_data->>'phone_number',
        COALESCE(NEW.raw_user_meta_data->>'role', 'FARMER'),
        FALSE
    )
    ON CONFLICT (id) DO UPDATE SET
        full_name = EXCLUDED.full_name,
        email = EXCLUDED.email;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop trigger if already exists and recreate
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- =================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =================================================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ponds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fish_stocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.feeding_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.maintenance_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;

-- Profiles Policies
CREATE POLICY "Public profiles are viewable by authenticated users" ON public.profiles
    FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Users can update their own profile" ON public.profiles
    FOR UPDATE USING (auth.uid() = id);

-- Ponds Policies
CREATE POLICY "Farmers can view their own ponds and Vets/Admins can view all" ON public.ponds
    FOR SELECT USING (auth.uid() = farmer_id OR EXISTS (SELECT 1 FROM public.profiles WHERE profiles.id = auth.uid() AND profiles.role IN ('VET', 'ADMIN', 'EXPERT')));
CREATE POLICY "Farmers can insert their own ponds" ON public.ponds
    FOR INSERT WITH CHECK (auth.uid() = farmer_id);
CREATE POLICY "Farmers can update their own ponds" ON public.ponds
    FOR UPDATE USING (auth.uid() = farmer_id);
CREATE POLICY "Farmers can delete their own ponds" ON public.ponds
    FOR DELETE USING (auth.uid() = farmer_id);

-- Fish Stocks Policies
CREATE POLICY "Farmers and Vets can view fish stocks" ON public.fish_stocks
    FOR SELECT USING (EXISTS (SELECT 1 FROM public.ponds WHERE ponds.id = fish_stocks.pond_id AND ponds.farmer_id = auth.uid()) OR EXISTS (SELECT 1 FROM public.profiles WHERE profiles.id = auth.uid() AND profiles.role IN ('VET', 'ADMIN', 'EXPERT')));
CREATE POLICY "Farmers can insert fish stocks for their ponds" ON public.fish_stocks
    FOR INSERT WITH CHECK (EXISTS (SELECT 1 FROM public.ponds WHERE ponds.id = fish_stocks.pond_id AND ponds.farmer_id = auth.uid()));
CREATE POLICY "Farmers can update fish stocks for their ponds" ON public.fish_stocks
    FOR UPDATE USING (EXISTS (SELECT 1 FROM public.ponds WHERE ponds.id = fish_stocks.pond_id AND ponds.farmer_id = auth.uid()));
CREATE POLICY "Farmers can delete fish stocks for their ponds" ON public.fish_stocks
    FOR DELETE USING (EXISTS (SELECT 1 FROM public.ponds WHERE ponds.id = fish_stocks.pond_id AND ponds.farmer_id = auth.uid()));

-- Feeding Schedules Policies
CREATE POLICY "Farmers and Vets can view feeding schedules" ON public.feeding_schedules
    FOR SELECT USING (EXISTS (SELECT 1 FROM public.ponds WHERE ponds.id = feeding_schedules.pond_id AND ponds.farmer_id = auth.uid()) OR EXISTS (SELECT 1 FROM public.profiles WHERE profiles.id = auth.uid() AND profiles.role IN ('VET', 'ADMIN', 'EXPERT')));
CREATE POLICY "Farmers can insert feeding schedules" ON public.feeding_schedules
    FOR INSERT WITH CHECK (EXISTS (SELECT 1 FROM public.ponds WHERE ponds.id = feeding_schedules.pond_id AND ponds.farmer_id = auth.uid()));
CREATE POLICY "Farmers can update feeding schedules" ON public.feeding_schedules
    FOR UPDATE USING (EXISTS (SELECT 1 FROM public.ponds WHERE ponds.id = feeding_schedules.pond_id AND ponds.farmer_id = auth.uid()));

-- Maintenance Logs Policies
CREATE POLICY "Farmers and Vets can view maintenance logs" ON public.maintenance_logs
    FOR SELECT USING (auth.uid() = farmer_id OR EXISTS (SELECT 1 FROM public.profiles WHERE profiles.id = auth.uid() AND profiles.role IN ('VET', 'ADMIN', 'EXPERT')));
CREATE POLICY "Farmers can insert maintenance logs" ON public.maintenance_logs
    FOR INSERT WITH CHECK (auth.uid() = farmer_id);
CREATE POLICY "Farmers can update maintenance logs" ON public.maintenance_logs
    FOR UPDATE USING (auth.uid() = farmer_id);

-- Chat Messages Policies
CREATE POLICY "Users can view messages sent to/from them or general" ON public.chat_messages
    FOR SELECT USING (auth.uid() = sender_id OR auth.uid() = receiver_id OR receiver_id IS NULL);
CREATE POLICY "Users can insert chat messages" ON public.chat_messages
    FOR INSERT WITH CHECK (auth.uid() = sender_id);

ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Announcements are public" ON public.announcements
    FOR SELECT USING (true);
CREATE POLICY "Only Vets or Admins can insert announcements" ON public.announcements
    FOR INSERT WITH CHECK (EXISTS (SELECT 1 FROM public.profiles WHERE profiles.id = auth.uid() AND (profiles.role = 'VET' OR profiles.role = 'ADMIN')));
CREATE POLICY "Only Vets or Admins can update announcements" ON public.announcements
    FOR UPDATE USING (EXISTS (SELECT 1 FROM public.profiles WHERE profiles.id = auth.uid() AND (profiles.role = 'VET' OR profiles.role = 'ADMIN')));


-- =================================================================
-- SUPABASE STORAGE BUCKET CREATION & POLICIES
-- =================================================================
INSERT INTO storage.buckets (id, name, public)
VALUES ('chat-images', 'chat-images', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public)
VALUES ('tutorials', 'tutorials', true)
ON CONFLICT (id) DO NOTHING;

-- Storage Policies for chat-images
CREATE POLICY "Chat images public read access" ON storage.objects
    FOR SELECT USING (bucket_id = 'chat-images');
CREATE POLICY "Authenticated users can upload chat images" ON storage.objects
    FOR INSERT WITH CHECK (bucket_id = 'chat-images' AND auth.role() = 'authenticated');

-- Storage Policies for tutorials
CREATE POLICY "Tutorials public read access" ON storage.objects
    FOR SELECT USING (bucket_id = 'tutorials');
