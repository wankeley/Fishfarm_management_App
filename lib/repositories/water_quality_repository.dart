
import '../models/water_quality_model.dart';
import '../services/supabase_service.dart';

class WaterQualityRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  Future<List<WaterQualityReading>> getByPondId(String pondId, {int limit = 30}) async {
    if (!_supabaseService.isInitialized) throw Exception('Supabase is not initialized');
    
    final response = await _supabaseService.client
        .from('water_quality_readings')
        .select()
        .eq('pond_id', pondId)
        .order('recorded_at', ascending: false)
        .limit(limit);

    return (response as List).map((map) => WaterQualityReading.fromMap(map)).toList();
  }

  Future<WaterQualityReading?> getLatestByPondId(String pondId) async {
    final readings = await getByPondId(pondId, limit: 1);
    if (readings.isNotEmpty) {
      return readings.first;
    }
    return null;
  }

  Future<WaterQualityReading> addReading(WaterQualityReading reading) async {
    if (!_supabaseService.isInitialized) throw Exception('Supabase is not initialized');
    
    final response = await _supabaseService.client
        .from('water_quality_readings')
        .insert(reading.toMap())
        .select()
        .single();
    return WaterQualityReading.fromMap(response);
  }
}
