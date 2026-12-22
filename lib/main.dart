import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'database/database_helper.dart';
import 'providers/auth_provider.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding/video_onboarding_screen.dart';
import 'screens/vet_dashboard_screen.dart';
import 'services/connectivity_service.dart';
import 'services/notification_service.dart';
import 'services/offline_sync_service.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';
import 'widgets/app_widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize local SQLite database & demo seed data
  try {
    await DatabaseHelper.instance.database;
  } catch (e) {
    debugPrint('SQLite initialization warning: $e');
  }

  // Initialize Supabase (falls back to Local SQLite Demo Mode when unconfigured)
  try {
    await SupabaseService.instance.initialize();
  } catch (e) {
    debugPrint('Supabase initialization warning: $e');
  }

  // Initialize local notifications
  try {
    await NotificationService.instance.initialize();
  } catch (e) {
    debugPrint('Notification initialization warning: $e');
  }

  // Initialize connectivity monitoring & offline sync queue
  try {
    await ConnectivityService.instance.initialize();
    OfflineSyncService.instance.initialize();
  } catch (e) {
    debugPrint('Connectivity initialization warning: $e');
  }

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
      title: 'AquaFarm Pro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      builder: (context, child) {
        return StreamBuilder<bool>(
          stream: ConnectivityService.instance.onlineStatusStream,
          initialData: ConnectivityService.instance.isOnline,
          builder: (context, snapshot) {
            final isOnline = snapshot.data ?? true;
            return Stack(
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
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.accentDanger.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.cloud_off_rounded, color: Colors.white, size: 16),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Offline Mode — saving locally to SQLite',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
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
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: AppBackground(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.accentCyan.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.accentCyan.withValues(alpha: 0.45),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accentCyan.withValues(alpha: 0.35),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    size: 44,
                    color: AppColors.accentCyan,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'AquaFarm Pro',
                  style: GoogleFonts.poppins(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Loading your aquaculture workspace...',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 26),
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.accentCyan,
                  ),
                ),
              ],
            ),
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

        if (user != null &&
            (user.role.toUpperCase() == 'VET' || user.role.toUpperCase() == 'EXPERT')) {
          return const VetDashboardScreen();
        }

        if (user != null && !user.setupComplete) {
          return const VideoOnboardingScreen();
        }

        return const DashboardScreen();
      },
    );
  }
}
