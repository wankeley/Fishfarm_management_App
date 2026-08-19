import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';

import '../providers/auth_provider.dart';
import '../repositories/pond_repository.dart';
import '../repositories/stock_repository.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/water_quality_repository.dart';
import '../repositories/announcement_repository.dart';
import '../repositories/chat_repository.dart';
import '../models/pond_model.dart';
import '../models/fish_stock_model.dart';
import '../models/feeding_schedule_model.dart';
import '../models/water_quality_model.dart';
import '../models/announcement_model.dart';
import '../services/notification_service.dart';
import 'login_screen.dart';
import 'ponds/pond_list_screen.dart';
import 'chat/chat_screen.dart';
import 'onboarding/video_onboarding_screen.dart';
import 'disease_diagnostic_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const AnalyticsHomeTab(),
    const PondListScreen(),
    const FeedingSchedulerTab(),
    const ChatScreen(),
  ];

  final List<String> _titles = [
    'Aqua Analytics',
    'Ponds & Stock',
    'Feeding Scheduler',
    'Vet Chat',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: false,
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        centerTitle: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF06B6D4).withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF06B6D4).withValues(alpha: 0.4)),
              ),
              child: const Icon(Icons.water_drop_rounded, color: Color(0xFF06B6D4), size: 22),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _titles[_currentIndex],
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.white,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: const Icon(Icons.ondemand_video_rounded, color: Colors.white, size: 20),
            ),
            tooltip: 'Tutorial Videos',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const VideoOnboardingScreen()),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: const Icon(Icons.more_vert_rounded, color: Colors.white, size: 20),
            ),
            onSelected: (value) async {
              if (value == 'logout') {
                await Provider.of<AuthProvider>(context, listen: false).logout();
                if (context.mounted) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                  );
                }
              } else if (value == 'tutorials') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const VideoOnboardingScreen()),
                );
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'tutorials',
                child: Row(
                  children: [
                    const Icon(Icons.play_circle_fill, color: Color(0xFF0284C7)),
                    const SizedBox(width: 10),
                    Text('Onboarding Guides', style: GoogleFonts.poppins()),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    const Icon(Icons.logout, color: Colors.redAccent),
                    const SizedBox(width: 10),
                    Text('Logout', style: GoogleFonts.poppins(color: Colors.redAccent)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF0F172A),
              const Color(0xFF0284C7).withValues(alpha: 0.70),
              const Color(0xFF0F172A),
            ],
            stops: const [0.0, 0.50, 1.0],
          ),
        ),
        child: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            indicatorColor: const Color(0xFF0284C7).withValues(alpha: 0.35),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF06B6D4),
                );
              }
              return GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.6),
              );
            }),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) => setState(() => _currentIndex = index),
            backgroundColor: Colors.transparent,
            elevation: 0,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.analytics_outlined, color: Colors.white60),
                selectedIcon: Icon(Icons.analytics_rounded, color: Color(0xFF06B6D4)),
                label: 'Analytics',
              ),
              NavigationDestination(
                icon: Icon(Icons.water_outlined, color: Colors.white60),
                selectedIcon: Icon(Icons.water_rounded, color: Color(0xFF06B6D4)),
                label: 'Ponds & Stock',
              ),
              NavigationDestination(
                icon: Icon(Icons.schedule_outlined, color: Colors.white60),
                selectedIcon: Icon(Icons.schedule_rounded, color: Color(0xFF06B6D4)),
                label: 'Scheduler',
              ),
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline_rounded, color: Colors.white60),
                selectedIcon: Icon(Icons.support_agent_rounded, color: Color(0xFF06B6D4)),
                label: 'Vet Chat',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 1. ANALYTICS HOME TAB (Live Data & fl_chart Visualizations)
// ==========================================

class AnalyticsHomeTab extends StatefulWidget {
  const AnalyticsHomeTab({super.key});

  @override
  State<AnalyticsHomeTab> createState() => _AnalyticsHomeTabState();
}

class _AnalyticsHomeTabState extends State<AnalyticsHomeTab> {
  final PondRepository _pondRepository = PondRepository();
  final StockRepository _stockRepository = StockRepository();
  final ScheduleRepository _scheduleRepository = ScheduleRepository();
  final AnnouncementRepository _announcementRepository = AnnouncementRepository();
  final ChatRepository _chatRepository = ChatRepository();

  int _pondCount = 0;
  int _stockCount = 0;
  double _totalBiomassKg = 0;
  int _scheduleCount = 0;
  int _unreadMessagesCount = 0;
  Map<String, double> _speciesBiomassMap = {};
  List<Announcement> _recentAnnouncements = [];
  bool _isLoading = true;
  int _touchedPieIndex = -1;

  final List<Color> _chartColors = const [
    Color(0xFF06B6D4), // Cyan
    Color(0xFF10B981), // Emerald
    Color(0xFFF59E0B), // Amber
    Color(0xFF8B5CF6), // Purple
    Color(0xFFEC4899), // Pink
    Color(0xFF3B82F6), // Blue
  ];

  @override
  void initState() {
    super.initState();
    _loadLiveAppData();
  }

  Future<void> _loadLiveAppData() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final farmerId = authProvider.currentUser?.id ?? '00000000-0000-0000-0000-000000000000';

      final ponds = await _pondRepository.getByFarmerId(farmerId);
      _pondCount = ponds.length;

      int totalStock = 0;
      double biomassKg = 0;
      int totalSchedules = 0;
      final Map<String, double> speciesMap = {};

      for (var pond in ponds) {
        if (pond.id != null) {
          final stocks = await _stockRepository.getByPondId(pond.id!);
          for (var stock in stocks) {
            totalStock += stock.quantity;
            final weightInKg = stock.averageWeight > 10 ? stock.averageWeight / 1000.0 : stock.averageWeight;
            final stockBiomass = stock.quantity * weightInKg;
            biomassKg += stockBiomass;

            final specName = stock.species.trim().isNotEmpty ? stock.species.trim() : 'Unspecified';
            speciesMap[specName] = (speciesMap[specName] ?? 0) + stockBiomass;
          }

          final schedules = await _scheduleRepository.getByPondId(pond.id!);
          totalSchedules += schedules.length;
        }
      }

      // Fetch Announcements
      final announcements = await _announcementRepository.getAnnouncements();
      
      // Fetch Messages (Mocking unread count based on total messages for demo)
      final msgs = await _chatRepository.getMessages(farmerId);
      final unreadCount = msgs.length; // Simply showing count for demo

      if (mounted) {
        setState(() {
          _stockCount = totalStock;
          _totalBiomassKg = biomassKg;
          _scheduleCount = totalSchedules;
          _speciesBiomassMap = speciesMap;
          _recentAnnouncements = announcements.take(3).toList();
          _unreadMessagesCount = unreadCount;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading live app data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Method _showAddWaterReadingModal removed

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).currentUser;

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF06B6D4)),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadLiveAppData,
      color: const Color(0xFF06B6D4),
      backgroundColor: const Color(0xFF0F172A),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18.0, 10.0, 18.0, 30.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting Banner Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.80),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: const Color(0xFF0284C7).withValues(alpha: 0.2),
                    child: const Icon(Icons.person_pin_rounded, color: Color(0xFF06B6D4), size: 34),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Welcome back,', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white70)),
                        Text(
                          user?.fullName ?? 'Aqua Farmer',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Supabase Live Data',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: const Color(0xFF10B981),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06B6D4).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF06B6D4).withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      user?.role ?? 'FARMER',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF06B6D4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Key Metric Cards Grid
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    title: 'Active Ponds',
                    value: '$_pondCount Ponds',
                    icon: Icons.water_rounded,
                    color: const Color(0xFF06B6D4),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    title: 'Fish Stock',
                    value: '$_stockCount Fishes',
                    icon: Icons.phishing_rounded,
                    color: const Color(0xFF10B981),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    title: 'Total Biomass',
                    value: '${_totalBiomassKg.toStringAsFixed(1)} kg',
                    icon: Icons.scale_rounded,
                    color: const Color(0xFF8B5CF6),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    title: 'Active Schedules',
                    value: '$_scheduleCount Timetables',
                    icon: Icons.schedule_rounded,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // QUICK ACTION: DISEASE DIAGNOSTIC
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF8B5CF6).withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const DiseaseDiagnosticScreen()),
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.medical_services_rounded, color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Disease Diagnostics', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                              Text('Identify diseases from symptoms', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white.withValues(alpha: 0.8))),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),


            // MESSAGES & NOTIFICATIONS CARD
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Messages & Notifications',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Icon(Icons.notifications_active_rounded, color: Color(0xFF06B6D4)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () {
                      final parent = context.findAncestorStateOfType<_DashboardScreenState>();
                      if (parent != null) {
                         parent.setState(() => parent._currentIndex = 3);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: const Color(0xFF06B6D4).withValues(alpha: 0.2),
                            child: const Icon(Icons.mark_email_unread_rounded, color: Color(0xFF06B6D4)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$_unreadMessagesCount Unread Messages',
                                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                Text(
                                  'From AI Vet Consultant',
                                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // DISEASE OUTBREAK ALERTS CARD
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Disease Outbreak Alerts',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Icon(Icons.warning_rounded, color: Color(0xFFF59E0B)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_recentAnnouncements.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: Center(
                        child: Text(
                          'No recent outbreaks in your area.',
                          style: GoogleFonts.poppins(fontSize: 13, color: Colors.white60),
                        ),
                      ),
                    )
                  else
                    ..._recentAnnouncements.map((ann) {
                      final bool isHigh = ann.severity == 'high' || ann.severity == 'critical';
                      final color = isHigh ? const Color(0xFFEF4444) : const Color(0xFFF59E0B);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: color.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    ann.title,
                                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    ann.severity.toUpperCase(),
                                    style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              ann.description,
                              style: GoogleFonts.poppins(fontSize: 12, color: Colors.white70),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.campaign_rounded, size: 14, color: Colors.white54),
                                const SizedBox(width: 4),
                                Text(
                                  'By ${ann.creatorName ?? "Admin"}',
                                  style: GoogleFonts.poppins(fontSize: 11, color: Colors.white54),
                                ),
                              ],
                            )
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // SPECIES BIOMASS PIE CHART (fl_chart)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Species Biomass Distribution',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Proportional weight break-down from live stock entries',
                    style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60),
                  ),
                  const SizedBox(height: 20),
                  if (_speciesBiomassMap.isNotEmpty) ...[
                    SizedBox(
                      height: 200,
                      child: PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            touchCallback: (FlTouchEvent event, pieTouchResponse) {
                              setState(() {
                                if (!event.isInterestedForInteractions ||
                                    pieTouchResponse == null ||
                                    pieTouchResponse.touchedSection == null) {
                                  _touchedPieIndex = -1;
                                  return;
                                }
                                _touchedPieIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                              });
                            },
                          ),
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 3,
                          centerSpaceRadius: 40,
                          sections: _buildPieChartSections(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: _buildPieLegendItems(),
                    ),
                  ] else
                    Container(
                      height: 140,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.pie_chart_outline_rounded, color: Colors.white24, size: 40),
                            const SizedBox(height: 6),
                            Text(
                              'No active stock batches registered yet.',
                              style: GoogleFonts.poppins(fontSize: 12, color: Colors.white54),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Water trend logic removed

  List<PieChartSectionData> _buildPieChartSections() {
    final entries = _speciesBiomassMap.entries.toList();
    double total = 0;
    for (var e in entries) {
      total += e.value;
    }

    return List.generate(entries.length, (i) {
      final isTouched = i == _touchedPieIndex;
      final fontSize = isTouched ? 16.0 : 12.0;
      final radius = isTouched ? 55.0 : 45.0;
      final entry = entries[i];
      final percentage = total > 0 ? (entry.value / total * 100).toStringAsFixed(0) : '0';
      final color = _chartColors[i % _chartColors.length];

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: '$percentage%',
        radius: radius,
        titleStyle: GoogleFonts.poppins(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    });
  }

  List<Widget> _buildPieLegendItems() {
    final entries = _speciesBiomassMap.entries.toList();
    return List.generate(entries.length, (i) {
      final color = _chartColors[i % _chartColors.length];
      final entry = entries[i];
      return _buildLegendItem('${entry.key} (${entry.value.toStringAsFixed(0)} kg)', color);
    });
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.80),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.white60,
            ),
          ),
        ],
      ),
    );
  }

  // Method _buildGaugeItem removed

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white70),
        ),
      ],
    );
  }
}

// ==========================================
// 2. FEEDING SCHEDULER TAB (Real Persisted Data)
// ==========================================
class FeedingSchedulerTab extends StatefulWidget {
  const FeedingSchedulerTab({super.key});

  @override
  State<FeedingSchedulerTab> createState() => _FeedingSchedulerTabState();
}

class _FeedingSchedulerTabState extends State<FeedingSchedulerTab> {
  final PondRepository _pondRepository = PondRepository();
  final ScheduleRepository _scheduleRepository = ScheduleRepository();

  double _feedAmountKg = 15.0;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 30);
  bool _notificationsEnabled = true;
  String _selectedPond = 'Select Pond';
  List<Pond> _ponds = [];

  final List<Map<String, dynamic>> _schedules = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPondsAndSchedules();
  }

  Future<void> _loadPondsAndSchedules() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final farmerId = authProvider.currentUser?.id ?? '00000000-0000-0000-0000-000000000000';
      final loadedPonds = await _pondRepository.getByFarmerId(farmerId);
      _ponds = loadedPonds;

      final List<Map<String, dynamic>> loadedSchedules = [];

      if (_ponds.isNotEmpty) {
        _selectedPond = _ponds.first.name;
        for (var p in _ponds) {
          if (p.id != null) {
            final scheds = await _scheduleRepository.getByPondId(p.id!);
            for (var s in scheds) {
              loadedSchedules.add({
                'id': s.id,
                'pond': p.name,
                'time': s.scheduleTime,
                'feedType': s.feedType,
                'quantity': '${s.quantity} kg',
                'active': s.active,
              });
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _schedules.clear();
          _schedules.addAll(loadedSchedules);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading schedules: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _addSchedule() async {
    if (_ponds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please create a pond first in the Ponds & Stock tab.'),
          backgroundColor: Colors.amber.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final targetPond = _ponds.firstWhere(
      (p) => p.name == _selectedPond,
      orElse: () => _ponds.first,
    );

    // Request permissions before scheduling
    await NotificationService.instance.requestPermissions();

    final newSchedule = FeedingSchedule(
      feedType: 'Standard Aqua Pellets',
      scheduleTime: _selectedTime.format(context),
      quantity: _feedAmountKg,
      frequency: 'Daily',
      active: _notificationsEnabled,
      pondId: targetPond.id ?? 'pond-001',
    );

    try {
      final addedSched = await _scheduleRepository.addSchedule(newSchedule);

      setState(() {
        _schedules.insert(0, {
          'id': addedSched.id,
          'pond': targetPond.name,
          'time': _selectedTime.format(context),
          'feedType': 'Standard Aqua Pellets',
          'quantity': '${_feedAmountKg.toStringAsFixed(1)} kg',
          'active': _notificationsEnabled,
        });
      });

      if (_notificationsEnabled) {
        // Schedule push notification
        final id = DateTime.now().millisecondsSinceEpoch % 100000;
        await NotificationService.instance.scheduleFeedingReminder(
          id,
          'Feeding Time: ${targetPond.name}',
          'Time to feed your fish ${_feedAmountKg.toStringAsFixed(1)} kg of Standard Aqua Pellets.',
          _selectedTime.hour,
          _selectedTime.minute,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.notifications_active_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Text('Feeding schedule saved for ${_selectedTime.format(context)}!'),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Supabase Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _deleteSchedule(int index) async {
    final sched = _schedules[index];
    if (sched['id'] == null) return;
    
    // Show confirmation
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: Text('Delete Schedule', style: GoogleFonts.poppins(color: Colors.white)),
        content: Text('Are you sure you want to delete this feeding schedule?', style: GoogleFonts.poppins(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.white60)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: GoogleFonts.poppins(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _scheduleRepository.deleteSchedule(sched['id']);
        setState(() {
          _schedules.removeAt(index);
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Schedule deleted successfully.'), backgroundColor: Colors.redAccent),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting schedule: $e'), backgroundColor: Colors.redAccent),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4)));
    }

    return RefreshIndicator(
      onRefresh: _loadPondsAndSchedules,
      color: const Color(0xFF06B6D4),
      backgroundColor: const Color(0xFF0F172A),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18.0, 10.0, 18.0, 30.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
                        ),
                        child: const Icon(Icons.restaurant_rounded, color: Color(0xFFF59E0B), size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Smart Feeding Setup',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Live timetable & notification alerts',
                              style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Select Pond
                  Text(
                    'Target Pond',
                    style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  if (_ponds.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: _selectedPond.isEmpty || !_ponds.any((p) => p.name == _selectedPond) ? _ponds.first.name : _selectedPond,
                      dropdownColor: const Color(0xFF0F172A),
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF0F172A).withValues(alpha: 0.6),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      items: _ponds
                          .map((p) => DropdownMenuItem(value: p.name, child: Text(p.name, style: const TextStyle(color: Colors.white))))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedPond = val);
                      },
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'No active ponds available. Add a pond first.',
                        style: GoogleFonts.poppins(fontSize: 13, color: Colors.white60),
                      ),
                    ),
                  const SizedBox(height: 16),

                  // Time Picker Row
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Feeding Time', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                            const SizedBox(height: 6),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showTimePicker(context: context, initialTime: _selectedTime);
                                if (picked != null) setState(() => _selectedTime = picked);
                              },
                              icon: const Icon(Icons.access_time_rounded, color: Color(0xFF06B6D4)),
                              label: Text(
                                _selectedTime.format(context),
                                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                                side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Reminders', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A).withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Alert', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white)),
                                  Switch(
                                    value: _notificationsEnabled,
                                    activeTrackColor: const Color(0xFF0284C7),
                                    onChanged: (val) => setState(() => _notificationsEnabled = val),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Feed Quantity Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Feed Quantity (kg)', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                      Text(
                        '${_feedAmountKg.toStringAsFixed(1)} kg',
                        style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF06B6D4)),
                      ),
                    ],
                  ),
                  Slider(
                    value: _feedAmountKg,
                    min: 1.0,
                    max: 50.0,
                    divisions: 98,
                    activeColor: const Color(0xFF06B6D4),
                    onChanged: (val) => setState(() => _feedAmountKg = val),
                  ),
                  const SizedBox(height: 16),

                  // Create Schedule Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _addSchedule,
                      icon: const Icon(Icons.add_alert_rounded),
                      label: Text('Save Feeding Schedule', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Schedules List Header
            Text(
              'Active Timetable & Reminders',
              style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 12),

            // Timetable Cards
            if (_schedules.isNotEmpty)
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _schedules.length,
                itemBuilder: (context, index) {
                  final item = _schedules[index];
                  return Dismissible(
                    key: Key(item['id'] ?? index.toString()),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete_forever_rounded, color: Colors.white),
                    ),
                    confirmDismiss: (direction) async {
                       _deleteSchedule(index);
                       return false; // delete handled manually to await dialog
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF06B6D4).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.alarm_rounded, color: Color(0xFF06B6D4), size: 24),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['pond'],
                                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                Text(
                                  '${item['feedType']} • ${item['quantity']}',
                                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                item['time'],
                                style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF06B6D4)),
                              ),
                              Switch(
                                value: item['active'],
                                activeTrackColor: const Color(0xFF10B981),
                                onChanged: (val) async {
                                  // Update state immediately for UI
                                  setState(() => item['active'] = val);
                                  // Update backend
                                  try {
                                    final sched = await _scheduleRepository.getByPondId(_ponds.firstWhere((p) => p.name == item['pond']).id!).then((list) => list.firstWhere((s) => s.id == item['id']));
                                    await _scheduleRepository.updateSchedule(sched.copyWith(active: val));
                                  } catch (e) {
                                    debugPrint('Update active failed: $e');
                                    // Revert
                                    setState(() => item['active'] = !val);
                                  }
                                },
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 20),
                            onPressed: () => _deleteSchedule(index),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              )
            else
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.schedule_rounded, color: Colors.white38, size: 36),
                      const SizedBox(height: 8),
                      Text(
                        'No feeding timetables saved yet.',
                        style: GoogleFonts.poppins(fontSize: 13, color: Colors.white70),
                      ),
                      Text(
                        'Use the form above to add feeding alerts for your ponds.',
                        style: GoogleFonts.poppins(fontSize: 11, color: Colors.white38),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
