import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'services/supabase_service.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/vet_dashboard_screen.dart';
import 'screens/onboarding/video_onboarding_screen.dart';
import 'services/notification_service.dart';
import 'services/connectivity_service.dart';
import 'services/offline_sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase backend service
  await SupabaseService.instance.initialize();

  // Initialize Notifications
  await NotificationService.instance.initialize();

  // Initialize Offline Services
  await ConnectivityService.instance.initialize();
  OfflineSyncService.instance.initialize();

  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const FishFarmingApp(),
    ),
  );
}

class FishFarmingApp extends StatelessWidget {
  const FishFarmingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fish Farming Mgt',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue.shade600,
          primary: Colors.blue.shade600,
          secondary: Colors.blueAccent,
        ),
        useMaterial3: true,
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      builder: (context, child) {
        return StreamBuilder<bool>(
          stream: ConnectivityService.instance.onlineStatusStream,
          initialData: ConnectivityService.instance.isOnline,
          builder: (context, snapshot) {
            final isOnline = snapshot.data ?? true;
            return Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                children: [
                  if (child != null) child,
                  if (!isOnline)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: SafeArea(
                        child: Material(
                          color: Colors.transparent,
                          child: Container(
                            color: Colors.redAccent,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              'Offline Mode - Changes will sync when reconnected',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
      home: const AuthCheckWrapper(),
    );
  }
}

class AuthCheckWrapper extends StatefulWidget {
  const AuthCheckWrapper({super.key});

  @override
  State<AuthCheckWrapper> createState() => _AuthCheckWrapperState();
}

class _AuthCheckWrapperState extends State<AuthCheckWrapper> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.checkAuthStatus();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.water, size: 64, color: Colors.blue.shade600),
              const SizedBox(height: 24),
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('Loading Fish Farming Hub...'),
            ],
          ),
        ),
      );
    }

    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        if (!authProvider.isLoggedIn) {
          return const LoginScreen();
        }

        final user = authProvider.currentUser;

        // Route to Vet Dashboard if user is a VET or EXPERT (skip onboarding)
        if (user != null && (user.role.toUpperCase() == 'VET' || user.role.toUpperCase() == 'EXPERT')) {
          return const VetDashboardScreen();
        }

        // Only farmers go through onboarding when setup is incomplete
        if (user != null && !user.setupComplete) {
          return const VideoOnboardingScreen();
        }

        return const DashboardScreen();
      },
    );
  }
}
