import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../database/database_helper.dart';
import '../models/announcement_model.dart';
import '../models/feeding_schedule_model.dart';
import '../models/maintenance_log_model.dart';
import '../models/pond_model.dart';
import '../models/water_quality_model.dart';
import '../providers/auth_provider.dart';
import '../repositories/announcement_repository.dart';
import '../repositories/chat_repository.dart';
import '../repositories/maintenance_repository.dart';
import '../repositories/pond_repository.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/stock_repository.dart';
import '../repositories/water_quality_repository.dart';
import '../services/connectivity_service.dart';
import '../services/notification_service.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'chat/chat_screen.dart';
import 'disease_diagnostic_screen.dart';
import 'login_screen.dart';
import 'onboarding/video_onboarding_screen.dart';
import 'ponds/pond_list_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  final ValueNotifier<int> _refreshNotifier = ValueNotifier<int>(0);

  late final List<Widget> _screens;

  final List<String> _titles = [
    'Aqua Analytics',
    'Ponds & Stock',
    'Feeding Scheduler',
    'Vet Chat',
  ];

  @override
  void initState() {
    super.initState();
    _screens = [
      AnalyticsHomeTab(
        refreshNotifier: _refreshNotifier,
        onNavigateTab: _selectTab,
        onDataChanged: _triggerRefresh,
      ),
      PondListScreen(
        refreshNotifier: _refreshNotifier,
        onDataChanged: _triggerRefresh,
      ),
      FeedingSchedulerTab(
        refreshNotifier: _refreshNotifier,
        onDataChanged: _triggerRefresh,
      ),
      const ChatScreen(),
    ];
  }

  @override
  void dispose() {
    _refreshNotifier.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    if (index == 0 || index == 2) {
      _refreshNotifier.value++;
    }
  }

  void _triggerRefresh() {
    _refreshNotifier.value++;
  }

  Future<void> _confirmResetDemoData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Demo Data?'),
        content: const Text(
          'This restores the pre-loaded SQLite demo ponds, fish stocks, water readings, schedules, maintenance tasks, and vet messages.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentAmber),
            child: const Text('Reset Demo'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.resetDemoData();
      _triggerRefresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('SQLite demo data restored.'),
            backgroundColor: AppColors.accentEmerald,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = SupabaseService.instance.isDemoMode;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.accentCyan.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accentCyan.withValues(alpha: 0.4)),
              ),
              child: const Icon(
                Icons.water_drop_rounded,
                color: AppColors.accentCyan,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _titles[_currentIndex],
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    isDemo ? 'AquaFarm Pro • Demo SQLite' : 'AquaFarm Pro • Cloud Sync',
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: _buildAppBarAction(Icons.ondemand_video_rounded),
            tooltip: 'Tutorial Videos',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const VideoOnboardingScreen()),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: _buildAppBarAction(Icons.more_vert_rounded),
            onSelected: (value) async {
              if (value == 'logout') {
                await Provider.of<AuthProvider>(context, listen: false).logout();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                    (route) => false,
                  );
                }
              } else if (value == 'tutorials') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const VideoOnboardingScreen()),
                );
              } else if (value == 'reset_demo') {
                await _confirmResetDemoData();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'tutorials',
                child: Row(
                  children: [
                    const Icon(Icons.play_circle_fill_rounded, color: AppColors.accentCyan, size: 20),
                    const SizedBox(width: 10),
                    Text('Onboarding Guides', style: GoogleFonts.poppins(fontSize: 13)),
                  ],
                ),
              ),
              if (isDemo)
                PopupMenuItem(
                  value: 'reset_demo',
                  child: Row(
                    children: [
                      const Icon(Icons.restore_rounded, color: AppColors.accentAmber, size: 20),
                      const SizedBox(width: 10),
                      Text('Reset Demo Data', style: GoogleFonts.poppins(fontSize: 13)),
                    ],
                  ),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded, color: AppColors.accentDanger, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      'Sign Out',
                      style: GoogleFonts.poppins(fontSize: 13, color: AppColors.accentDanger),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: AppBackground(
        child: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.canvas,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _selectTab,
          backgroundColor: Colors.transparent,
          elevation: 0,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics_rounded),
              label: 'Analytics',
            ),
            NavigationDestination(
              icon: Icon(Icons.water_outlined),
              selectedIcon: Icon(Icons.water_rounded),
              label: 'Ponds',
            ),
            NavigationDestination(
              icon: Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule_rounded),
              label: 'Scheduler',
            ),
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: Icon(Icons.support_agent_rounded),
              label: 'Vet Chat',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBarAction(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Icon(icon, color: AppColors.textPrimary, size: 19),
    );
  }
}

// ==========================================
// 1. ANALYTICS HOME TAB
// ==========================================

class AnalyticsHomeTab extends StatefulWidget {
  final ValueNotifier<int> refreshNotifier;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onDataChanged;

  const AnalyticsHomeTab({
    super.key,
    required this.refreshNotifier,
    required this.onNavigateTab,
    required this.onDataChanged,
  });

  @override
  State<AnalyticsHomeTab> createState() => _AnalyticsHomeTabState();
}

class _AnalyticsHomeTabState extends State<AnalyticsHomeTab> {
  final PondRepository _pondRepository = PondRepository();
  final StockRepository _stockRepository = StockRepository();
  final ScheduleRepository _scheduleRepository = ScheduleRepository();
  final WaterQualityRepository _waterQualityRepository = WaterQualityRepository();
  final MaintenanceRepository _maintenanceRepository = MaintenanceRepository();
  final AnnouncementRepository _announcementRepository = AnnouncementRepository();
  final ChatRepository _chatRepository = ChatRepository();

  List<Pond> _ponds = [];
  int _stockCount = 0;
  double _totalBiomassKg = 0;
  int _scheduleCount = 0;
  int _messageCount = 0;
  double _avgPh = 0;
  double _avgTemp = 0;
  double _avgDo = 0;
  int _waterReadingCount = 0;
  Map<String, double> _speciesBiomassMap = {};
  List<Announcement> _recentAnnouncements = [];
  List<MaintenanceLog> _maintenanceLogs = [];
  bool _isLoading = true;
  int _touchedPieIndex = -1;

  final List<Color> _chartColors = const [
    AppColors.accentCyan,
    AppColors.accentEmerald,
    AppColors.accentAmber,
    AppColors.accentPurple,
    AppColors.accentPink,
    AppColors.accentSky,
  ];

  @override
  void initState() {
    super.initState();
    widget.refreshNotifier.addListener(_loadLiveAppData);
    _loadLiveAppData();
  }

  @override
  void dispose() {
    widget.refreshNotifier.removeListener(_loadLiveAppData);
    super.dispose();
  }

  Future<void> _loadLiveAppData() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final farmerId = authProvider.currentUser?.id ?? DatabaseHelper.demoFarmerId;

      final ponds = await _pondRepository.getByFarmerId(farmerId);

      int totalStock = 0;
      double biomassKg = 0;
      int totalSchedules = 0;
      double phSum = 0;
      double tempSum = 0;
      double doSum = 0;
      int wqCount = 0;
      final Map<String, double> speciesMap = {};

      for (final pond in ponds) {
        if (pond.id == null) continue;
        final stocks = await _stockRepository.getByPondId(pond.id!);
        for (final stock in stocks) {
          totalStock += stock.quantity;
          final weightInKg =
              stock.averageWeight > 10 ? stock.averageWeight / 1000.0 : stock.averageWeight;
          final stockBiomass = stock.quantity * weightInKg;
          biomassKg += stockBiomass;

          final specName = stock.species.trim().isNotEmpty ? stock.species.trim() : 'Unspecified';
          speciesMap[specName] = (speciesMap[specName] ?? 0) + stockBiomass;
        }

        final schedules = await _scheduleRepository.getByPondId(pond.id!);
        totalSchedules += schedules.length;

        final latestWq = await _waterQualityRepository.getLatestByPondId(pond.id!);
        if (latestWq != null) {
          phSum += latestWq.ph;
          tempSum += latestWq.temperature;
          doSum += latestWq.dissolvedOxygen;
          wqCount++;
        }
      }

      final announcements = await _announcementRepository.getAnnouncements();
      final maintenanceLogs = await _maintenanceRepository.getByFarmerId(farmerId);
      final msgs = await _chatRepository.getMessages(farmerId);

      if (mounted) {
        setState(() {
          _ponds = ponds;
          _stockCount = totalStock;
          _totalBiomassKg = biomassKg;
          _scheduleCount = totalSchedules;
          _speciesBiomassMap = speciesMap;
          _recentAnnouncements = announcements.take(3).toList();
          _maintenanceLogs = maintenanceLogs.take(5).toList();
          _messageCount = msgs.length;
          _waterReadingCount = wqCount;
          _avgPh = wqCount > 0 ? phSum / wqCount : 0;
          _avgTemp = wqCount > 0 ? tempSum / wqCount : 0;
          _avgDo = wqCount > 0 ? doSum / wqCount : 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading live app data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showLogWaterQualitySheet() async {
    if (_ponds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a pond first before logging water quality.'),
          backgroundColor: AppColors.accentAmber,
        ),
      );
      return;
    }

    String selectedPondId = _ponds.first.id!;
    final phController = TextEditingController(text: '7.2');
    final tempController = TextEditingController(text: '27.0');
    final doController = TextEditingController(text: '6.5');
    final ammoniaController = TextEditingController(text: '0.03');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            top: 22,
            left: 22,
            right: 22,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.accentCyan.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.science_rounded, color: AppColors.accentCyan),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Log Water Quality Reading',
                            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Record live pH, temperature, oxygen & ammonia',
                            style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text('Target Pond', style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: selectedPondId,
                  dropdownColor: AppColors.surfaceElevated,
                  items: _ponds
                      .where((p) => p.id != null)
                      .map((p) => DropdownMenuItem(value: p.id!, child: Text(p.name)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedPondId = val);
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildSheetField(phController, 'pH Level', '7.2'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSheetField(tempController, 'Temp (°C)', '27.0'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildSheetField(doController, 'DO (mg/L)', '6.5'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSheetField(ammoniaController, 'Ammonia (mg/L)', '0.03'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final ph = double.tryParse(phController.text.trim()) ?? 7.2;
                      final temp = double.tryParse(tempController.text.trim()) ?? 27.0;
                      final dissolved = double.tryParse(doController.text.trim()) ?? 6.5;
                      final ammonia = double.tryParse(ammoniaController.text.trim());

                      await _waterQualityRepository.addReading(
                        WaterQualityReading(
                          pondId: selectedPondId,
                          ph: ph,
                          temperature: temp,
                          dissolvedOxygen: dissolved,
                          ammonia: ammonia,
                        ),
                      );
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                      widget.onDataChanged();
                      await _loadLiveAppData();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Water quality reading saved to SQLite.'),
                            backgroundColor: AppColors.accentEmerald,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.save_rounded, size: 19),
                    label: const Text('Save Reading'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    phController.dispose();
    tempController.dispose();
    doController.dispose();
    ammoniaController.dispose();
  }

  Future<void> _showAddMaintenanceSheet() async {
    if (_ponds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a pond first before adding maintenance tasks.'),
          backgroundColor: AppColors.accentAmber,
        ),
      );
      return;
    }

    String selectedPondId = _ponds.first.id!;
    String selectedCategory = 'Water Quality';
    final taskController = TextEditingController();
    final descController = TextEditingController();
    final categories = ['Water Quality', 'Equipment', 'Filter & Drainage', 'Stock Health', 'Biosecurity'];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            top: 22,
            left: 22,
            right: 22,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New Maintenance Task',
                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedPondId,
                  dropdownColor: AppColors.surfaceElevated,
                  decoration: const InputDecoration(labelText: 'Pond'),
                  items: _ponds
                      .where((p) => p.id != null)
                      .map((p) => DropdownMenuItem(value: p.id!, child: Text(p.name)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedPondId = val);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  dropdownColor: AppColors.surfaceElevated,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedCategory = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: taskController,
                  decoration: const InputDecoration(
                    labelText: 'Task Name',
                    hintText: 'e.g. Clean inlet screen',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'Additional details...',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final taskName = taskController.text.trim();
                      if (taskName.isEmpty) return;

                      final authProvider = Provider.of<AuthProvider>(context, listen: false);
                      final farmerId = authProvider.currentUser?.id ?? DatabaseHelper.demoFarmerId;

                      await _maintenanceRepository.addLog(
                        MaintenanceLog(
                          pondId: selectedPondId,
                          farmerId: farmerId,
                          taskName: taskName,
                          category: selectedCategory,
                          description: descController.text.trim().isEmpty
                              ? null
                              : descController.text.trim(),
                        ),
                      );
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                      await _loadLiveAppData();
                    },
                    icon: const Icon(Icons.add_task_rounded, size: 19),
                    label: const Text('Add Task'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    taskController.dispose();
    descController.dispose();
  }

  Widget _buildSheetField(TextEditingController controller, String label, String hint) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  Future<void> _cycleMaintenanceStatus(MaintenanceLog log) async {
    if (log.id == null) return;
    final nextStatus = switch (log.status) {
      'Pending' => 'In Progress',
      'In Progress' => 'Completed',
      _ => 'Pending',
    };
    await _maintenanceRepository.updateStatus(log.id!, nextStatus);
    await _loadLiveAppData();
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).currentUser;
    final isDemo = SupabaseService.instance.isDemoMode;
    final isOnline = ConnectivityService.instance.isOnline;

    final String modeLabel;
    final Color modeColor;
    if (!isOnline) {
      modeLabel = 'Offline • Local SQLite';
      modeColor = AppColors.accentAmber;
    } else if (isDemo) {
      modeLabel = 'Local SQLite Demo';
      modeColor = AppColors.accentCyan;
    } else {
      modeLabel = 'Supabase Live';
      modeColor = AppColors.accentEmerald;
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accentCyan));
    }

    return RefreshIndicator(
      onRefresh: _loadLiveAppData,
      color: AppColors.accentCyan,
      backgroundColor: AppColors.surfaceElevated,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting Card
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.accentCyan, AppColors.accentBlue],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        (user?.fullName.isNotEmpty ?? false)
                            ? user!.fullName[0].toUpperCase()
                            : 'F',
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back,',
                          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        Text(
                          user?.fullName ?? DatabaseHelper.demoFarmerName,
                          style: GoogleFonts.poppins(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        StatusPill(label: modeLabel, color: modeColor),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2x2 KPI Grid
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    title: 'Active Ponds',
                    value: '${_ponds.length}',
                    subtitle: 'Units',
                    icon: Icons.water_rounded,
                    color: AppColors.accentCyan,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MetricTile(
                    title: 'Fish Stock',
                    value: NumberFormat.decimalPattern().format(_stockCount),
                    subtitle: 'Head',
                    icon: Icons.phishing_rounded,
                    color: AppColors.accentEmerald,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    title: 'Total Biomass',
                    value: '${_totalBiomassKg.toStringAsFixed(0)} kg',
                    subtitle: 'Est.',
                    icon: Icons.scale_rounded,
                    color: AppColors.accentPurple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MetricTile(
                    title: 'Feeding Plans',
                    value: '$_scheduleCount',
                    subtitle: 'Saved',
                    icon: Icons.schedule_rounded,
                    color: AppColors.accentAmber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Water Quality Card
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Water Quality Pulse',
                    subtitle: _waterReadingCount > 0
                        ? 'Latest avg across $_waterReadingCount pond${_waterReadingCount == 1 ? '' : 's'}'
                        : 'No readings logged yet',
                    trailing: TextButton.icon(
                      onPressed: _showLogWaterQualitySheet,
                      icon: const Icon(Icons.add_rounded, size: 17, color: AppColors.accentCyan),
                      label: Text(
                        'Log',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentCyan,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_waterReadingCount > 0)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildWaterGauge(
                          'pH',
                          _avgPh.toStringAsFixed(1),
                          (_avgPh / 14).clamp(0.0, 1.0),
                          (_avgPh >= 6.5 && _avgPh <= 8.5)
                              ? AppColors.accentCyan
                              : AppColors.accentAmber,
                        ),
                        _buildWaterGauge(
                          'Temp °C',
                          '${_avgTemp.toStringAsFixed(1)}°',
                          (_avgTemp / 40).clamp(0.0, 1.0),
                          _avgTemp <= 31 ? AppColors.accentAmber : AppColors.accentDanger,
                        ),
                        _buildWaterGauge(
                          'DO mg/L',
                          _avgDo.toStringAsFixed(1),
                          (_avgDo / 10).clamp(0.0, 1.0),
                          _avgDo >= 5.0 ? AppColors.accentEmerald : AppColors.accentDanger,
                        ),
                      ],
                    )
                  else
                    Center(
                      child: Text(
                        'Tap "Log" to add your first pH, temperature & oxygen reading.',
                        style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Quick Action: Disease Diagnostics
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentPurple.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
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
                  borderRadius: BorderRadius.circular(22),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.medical_services_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Disease Diagnostics',
                                style: GoogleFonts.poppins(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Match fish symptoms & send referrals to a vet',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.82),
                                ),
                              ),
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
            const SizedBox(height: 18),

            // Maintenance Checklist Card
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'Maintenance Checklist',
                    subtitle: 'Tap a status badge to advance task progress',
                    trailing: TextButton.icon(
                      onPressed: _showAddMaintenanceSheet,
                      icon: const Icon(Icons.add_rounded, size: 17, color: AppColors.accentEmerald),
                      label: Text(
                        'Task',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentEmerald,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_maintenanceLogs.isEmpty)
                    Text(
                      'No maintenance tasks yet.',
                      style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textSecondary),
                    )
                  else
                    ..._maintenanceLogs.map((log) {
                      final color = switch (log.status) {
                        'Completed' => AppColors.accentEmerald,
                        'In Progress' => AppColors.accentAmber,
                        _ => AppColors.accentCyan,
                      };
                      final isDone = log.status == 'Completed';

                      return InkWell(
                        onTap: () => _cycleMaintenanceStatus(log),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.canvas.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isDone
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: color,
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      log.taskName,
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: isDone
                                            ? AppColors.textSecondary
                                            : AppColors.textPrimary,
                                        decoration: isDone ? TextDecoration.lineThrough : null,
                                      ),
                                    ),
                                    Text(
                                      log.category,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              StatusPill(label: log.status, color: color),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Vet Chat Shortcut Card
            GlassCard(
              child: InkWell(
                onTap: () => widget.onNavigateTab(3),
                borderRadius: BorderRadius.circular(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.accentCyan.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.mark_email_unread_rounded,
                        color: AppColors.accentCyan,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vet Consultation',
                            style: GoogleFonts.poppins(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '$_messageCount message${_messageCount == 1 ? '' : 's'} with ${DatabaseHelper.demoVetName}',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Disease Outbreak Alerts Card
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Health & Outbreak Alerts',
                    subtitle: 'Latest advisories from veterinary specialists',
                    trailing: Icon(Icons.warning_amber_rounded, color: AppColors.accentAmber),
                  ),
                  const SizedBox(height: 14),
                  if (_recentAnnouncements.isEmpty)
                    Text(
                      'No active alerts in your region.',
                      style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textSecondary),
                    )
                  else
                    ..._recentAnnouncements.map((ann) {
                      final color = switch (ann.severity.toLowerCase()) {
                        'critical' || 'high' => AppColors.accentDanger,
                        'medium' => AppColors.accentAmber,
                        _ => AppColors.accentEmerald,
                      };
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: color.withValues(alpha: 0.28)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    ann.title,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                StatusPill(label: ann.severity.toUpperCase(), color: color),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              ann.description,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'By ${ann.creatorName ?? "Veterinary Desk"}',
                              style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Species Biomass Donut Chart
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Species Biomass Mix',
                    subtitle: 'Estimated weight breakdown across stocked batches',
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
                                _touchedPieIndex =
                                    pieTouchResponse.touchedSection!.touchedSectionIndex;
                              });
                            },
                          ),
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 3,
                          centerSpaceRadius: 42,
                          sections: _buildPieChartSections(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: _buildPieLegendItems(),
                    ),
                  ] else
                    Container(
                      height: 120,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.canvas.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          'No fish stock batches registered yet.',
                          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaterGauge(String title, String value, double percent, Color color) {
    return Column(
      children: [
        SizedBox(
          width: 74,
          height: 74,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: percent,
                strokeWidth: 7,
                backgroundColor: color.withValues(alpha: 0.14),
                color: color,
                strokeCap: StrokeCap.round,
              ),
              Center(
                child: Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  List<PieChartSectionData> _buildPieChartSections() {
    final entries = _speciesBiomassMap.entries.toList();
    final total = entries.fold<double>(0, (sum, e) => sum + e.value);

    return List.generate(entries.length, (i) {
      final isTouched = i == _touchedPieIndex;
      final entry = entries[i];
      final percentage = total > 0 ? (entry.value / total * 100).toStringAsFixed(0) : '0';
      final color = _chartColors[i % _chartColors.length];

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: '$percentage%',
        radius: isTouched ? 54 : 44,
        titleStyle: GoogleFonts.poppins(
          fontSize: isTouched ? 14 : 11.5,
          fontWeight: FontWeight.w700,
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
            '${entry.key} (${entry.value.toStringAsFixed(0)} kg)',
            style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      );
    });
  }
}

// ==========================================
// 2. FEEDING SCHEDULER TAB
// ==========================================

class FeedingSchedulerTab extends StatefulWidget {
  final ValueNotifier<int> refreshNotifier;
  final VoidCallback onDataChanged;

  const FeedingSchedulerTab({
    super.key,
    required this.refreshNotifier,
    required this.onDataChanged,
  });

  @override
  State<FeedingSchedulerTab> createState() => _FeedingSchedulerTabState();
}

class _FeedingSchedulerTabState extends State<FeedingSchedulerTab> {
  final PondRepository _pondRepository = PondRepository();
  final ScheduleRepository _scheduleRepository = ScheduleRepository();

  double _feedAmountKg = 10.0;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 0);
  bool _notificationsEnabled = true;
  String? _selectedPondId;
  String _selectedFeedType = '3mm Floating Tilapia Pellets';
  String _selectedFrequency = 'Daily';
  List<Pond> _ponds = [];
  List<FeedingSchedule> _schedules = [];
  bool _isLoading = true;

  final List<String> _feedTypes = const [
    '3mm Floating Tilapia Pellets',
    '4.5mm High-Protein Catfish Pellets',
    '1.5mm Starter Crumble',
    'Sinking Grow-Out Pellets',
  ];

  final List<String> _frequencies = const [
    'Daily',
    'Twice Daily',
    'Every 2 Days',
  ];

  @override
  void initState() {
    super.initState();
    widget.refreshNotifier.addListener(_loadPondsAndSchedules);
    _loadPondsAndSchedules();
  }

  @override
  void dispose() {
    widget.refreshNotifier.removeListener(_loadPondsAndSchedules);
    super.dispose();
  }

  Future<void> _loadPondsAndSchedules() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final farmerId = authProvider.currentUser?.id ?? DatabaseHelper.demoFarmerId;
      final loadedPonds = await _pondRepository.getByFarmerId(farmerId);

      final loadedSchedules = <FeedingSchedule>[];
      for (final p in loadedPonds) {
        if (p.id != null) {
          loadedSchedules.addAll(await _scheduleRepository.getByPondId(p.id!));
        }
      }

      if (mounted) {
        setState(() {
          _ponds = loadedPonds;
          if (_ponds.isNotEmpty &&
              (_selectedPondId == null || !_ponds.any((p) => p.id == _selectedPondId))) {
            _selectedPondId = _ponds.first.id;
          }
          _schedules = loadedSchedules;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading schedules: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _pondName(String pondId) {
    final pond = _ponds.where((p) => p.id == pondId).firstOrNull;
    return pond?.name ?? 'Pond';
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _addSchedule() async {
    if (_ponds.isEmpty || _selectedPondId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create a pond first in the Ponds tab.'),
          backgroundColor: AppColors.accentAmber,
        ),
      );
      return;
    }

    final pondName = _pondName(_selectedPondId!);
    final formattedTime = _formatTimeOfDay(_selectedTime);

    final newSchedule = FeedingSchedule(
      feedType: _selectedFeedType,
      scheduleTime: formattedTime,
      quantity: _feedAmountKg,
      frequency: _selectedFrequency,
      active: _notificationsEnabled,
      pondId: _selectedPondId!,
    );

    try {
      await _scheduleRepository.addSchedule(newSchedule);

      if (_notificationsEnabled) {
        try {
          await NotificationService.instance.requestPermissions();
          final id = DateTime.now().millisecondsSinceEpoch % 100000;
          await NotificationService.instance.scheduleFeedingReminder(
            id,
            'Feeding Time: $pondName',
            'Dispense ${_feedAmountKg.toStringAsFixed(1)} kg of $_selectedFeedType.',
            _selectedTime.hour,
            _selectedTime.minute,
          );
        } catch (e) {
          debugPrint('Notification scheduling skipped: $e');
        }
      }

      widget.onDataChanged();
      await _loadPondsAndSchedules();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Feeding schedule saved for $formattedTime.'),
            backgroundColor: AppColors.accentEmerald,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save schedule: $e'),
            backgroundColor: AppColors.accentDanger,
          ),
        );
      }
    }
  }

  Future<void> _toggleScheduleActive(FeedingSchedule schedule, bool value) async {
    final updated = schedule.copyWith(active: value);
    await _scheduleRepository.updateSchedule(updated);
    await _loadPondsAndSchedules();
  }

  Future<void> _deleteSchedule(FeedingSchedule schedule) async {
    if (schedule.id == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Schedule?'),
        content: Text('Remove ${_pondName(schedule.pondId)} (${schedule.scheduleTime})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.accentDanger)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _scheduleRepository.deleteSchedule(schedule.id!);
      widget.onDataChanged();
      await _loadPondsAndSchedules();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accentCyan));
    }

    return RefreshIndicator(
      onRefresh: _loadPondsAndSchedules,
      color: AppColors.accentCyan,
      backgroundColor: AppColors.surfaceElevated,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.accentAmber.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.restaurant_rounded,
                          color: AppColors.accentAmber,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Smart Feeding Setup',
                              style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Schedule feed rations & daily alerts',
                              style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  if (_ponds.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: _selectedPondId,
                      dropdownColor: AppColors.surfaceElevated,
                      decoration: const InputDecoration(labelText: 'Target Pond'),
                      items: _ponds
                          .where((p) => p.id != null)
                          .map((p) => DropdownMenuItem(value: p.id!, child: Text(p.name)))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedPondId = val),
                    )
                  else
                    const Text('Add a pond first to configure feeding schedules.'),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    initialValue: _selectedFeedType,
                    dropdownColor: AppColors.surfaceElevated,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Feed Type'),
                    items: _feedTypes
                        .map((f) => DropdownMenuItem(
                              value: f,
                              child: Text(f, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedFeedType = val);
                    },
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    initialValue: _selectedFrequency,
                    dropdownColor: AppColors.surfaceElevated,
                    decoration: const InputDecoration(labelText: 'Frequency'),
                    items: _frequencies
                        .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedFrequency = val);
                    },
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: _selectedTime,
                            );
                            if (picked != null) setState(() => _selectedTime = picked);
                          },
                          icon: const Icon(Icons.access_time_rounded, size: 18),
                          label: Text(_formatTimeOfDay(_selectedTime)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.canvas.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.borderStrong),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Alert', style: GoogleFonts.poppins(fontSize: 13)),
                              Switch(
                                value: _notificationsEnabled,
                                activeTrackColor: AppColors.accentCyan,
                                onChanged: (val) => setState(() => _notificationsEnabled = val),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Feed Quantity',
                        style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${_feedAmountKg.toStringAsFixed(1)} kg',
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentCyan,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _feedAmountKg,
                    min: 0.5,
                    max: 50.0,
                    divisions: 99,
                    activeColor: AppColors.accentCyan,
                    onChanged: (val) => setState(() => _feedAmountKg = val),
                  ),
                  const SizedBox(height: 10),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _addSchedule,
                      icon: const Icon(Icons.add_alert_rounded, size: 19),
                      label: const Text('Save Feeding Schedule'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            SectionHeader(
              title: 'Saved Timetables',
              subtitle: '${_schedules.length} active schedule${_schedules.length == 1 ? '' : 's'}',
            ),
            const SizedBox(height: 12),

            if (_schedules.isEmpty)
              const EmptyStateCard(
                icon: Icons.schedule_rounded,
                title: 'No feeding timetables yet',
                description: 'Create a schedule above to track daily feed quantities and alerts.',
              )
            else
              ..._schedules.map((sched) => GlassCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(15),
                    borderRadius: 20,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: (sched.active ? AppColors.accentCyan : AppColors.textMuted)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.alarm_rounded,
                            color: sched.active ? AppColors.accentCyan : AppColors.textMuted,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _pondName(sched.pondId),
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${sched.feedType} • ${sched.quantity.toStringAsFixed(1)} kg',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              StatusPill(
                                label: sched.frequency,
                                color: AppColors.accentAmber,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              sched.scheduleTime,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentCyan,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Switch(
                                  value: sched.active,
                                  activeTrackColor: AppColors.accentEmerald,
                                  onChanged: (val) => _toggleScheduleActive(sched, val),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                  onPressed: () => _deleteSchedule(sched),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
