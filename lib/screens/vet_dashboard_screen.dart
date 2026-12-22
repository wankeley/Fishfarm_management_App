import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../database/database_helper.dart';
import '../models/announcement_model.dart';
import '../models/chat_message_model.dart';
import '../models/fish_stock_model.dart';
import '../models/pond_model.dart';
import '../models/water_quality_model.dart';
import '../providers/auth_provider.dart';
import '../repositories/announcement_repository.dart';
import '../repositories/chat_repository.dart';
import '../repositories/pond_repository.dart';
import '../repositories/stock_repository.dart';
import '../repositories/user_repository.dart';
import '../repositories/water_quality_repository.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'login_screen.dart';

class VetDashboardScreen extends StatefulWidget {
  const VetDashboardScreen({super.key});

  @override
  State<VetDashboardScreen> createState() => _VetDashboardScreenState();
}

class _VetDashboardScreenState extends State<VetDashboardScreen> {
  int _currentIndex = 0;

  final List<String> _titles = [
    'Vet Overview',
    'Farm Analytics',
    'Farmer Chats',
  ];

  @override
  Widget build(BuildContext context) {
    final isDemo = SupabaseService.instance.isDemoMode;
    const screens = [
      _VetOverviewTab(),
      _VetAnalyticsTab(),
      _VetChatListTab(),
    ];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.accentEmerald.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accentEmerald.withValues(alpha: 0.4)),
              ),
              child: const Icon(
                Icons.medical_services_rounded,
                color: AppColors.accentEmerald,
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
                    isDemo ? 'Veterinary Desk • Demo SQLite' : 'Veterinary Desk • Cloud Sync',
                    style: GoogleFonts.poppins(fontSize: 10.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.person_rounded, color: AppColors.textPrimary, size: 19),
            ),
            onSelected: (val) async {
              if (val == 'logout') {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                await auth.logout();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded, color: AppColors.accentDanger, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      'Sign Out',
                      style: GoogleFonts.poppins(
                        color: AppColors.accentDanger,
                        fontWeight: FontWeight.w600,
                      ),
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
        glowColor: AppColors.accentEmerald,
        child: screens[_currentIndex],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.canvas,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            indicatorColor: AppColors.accentEmerald.withValues(alpha: 0.24),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.accentEmerald : AppColors.textSecondary,
              );
            }),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return IconThemeData(
                color: selected ? AppColors.accentEmerald : AppColors.textSecondary,
                size: selected ? 24 : 22,
              );
            }),
          ),
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard_rounded),
                label: 'Overview',
              ),
              NavigationDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights_rounded),
                label: 'Analytics',
              ),
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline_rounded),
                selectedIcon: Icon(Icons.chat_rounded),
                label: 'Chats',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 1. VET OVERVIEW TAB
// ==========================================
class _VetOverviewTab extends StatefulWidget {
  const _VetOverviewTab();

  @override
  State<_VetOverviewTab> createState() => _VetOverviewTabState();
}

class _VetOverviewTabState extends State<_VetOverviewTab> {
  final PondRepository _pondRepo = PondRepository();
  final StockRepository _stockRepo = StockRepository();
  final WaterQualityRepository _wqRepo = WaterQualityRepository();
  final AnnouncementRepository _announcementRepo = AnnouncementRepository();

  bool _isLoading = true;
  int _totalPonds = 0;
  int _totalFish = 0;
  double _totalBiomass = 0;
  double _avgPh = 0;
  double _avgTemp = 0;
  double _avgOxygen = 0;
  int _waterReadingCount = 0;
  List<Map<String, dynamic>> _pondSummaries = [];
  List<Announcement> _announcements = [];

  @override
  void initState() {
    super.initState();
    _loadVetOverview();
  }

  Future<void> _loadVetOverview() async {
    try {
      final ponds = await _pondRepo.getByFarmerId('');
      final announcements = await _announcementRepo.getAnnouncements();

      int totalFish = 0;
      double totalBiomass = 0;
      double phSum = 0;
      double tempSum = 0;
      double oxygenSum = 0;
      int wqCount = 0;
      final summaries = <Map<String, dynamic>>[];

      for (final pond in ponds) {
        if (pond.id == null) continue;
        final stocks = await _stockRepo.getByPondId(pond.id!);
        final wqReadings = await _wqRepo.getByPondId(pond.id!, limit: 5);

        int pondFish = 0;
        double pondBiomass = 0;
        for (final s in stocks) {
          pondFish += s.quantity;
          pondBiomass += s.quantity * s.averageWeight;
        }
        totalFish += pondFish;
        totalBiomass += pondBiomass;

        for (final r in wqReadings) {
          phSum += r.ph;
          tempSum += r.temperature;
          oxygenSum += r.dissolvedOxygen;
          wqCount++;
        }

        summaries.add({
          'pond': pond,
          'stocks': stocks,
          'latestReading': wqReadings.isNotEmpty ? wqReadings.first : null,
          'fishCount': pondFish,
          'biomass': pondBiomass,
        });
      }

      if (mounted) {
        setState(() {
          _totalPonds = ponds.length;
          _totalFish = totalFish;
          _totalBiomass = totalBiomass;
          _waterReadingCount = wqCount;
          _avgPh = wqCount > 0 ? phSum / wqCount : 0;
          _avgTemp = wqCount > 0 ? tempSum / wqCount : 0;
          _avgOxygen = wqCount > 0 ? oxygenSum / wqCount : 0;
          _pondSummaries = summaries;
          _announcements = announcements;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('VetOverview error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showCreateAnnouncementModal() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    String selectedSeverity = 'medium';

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
                        color: AppColors.accentAmber.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.campaign_rounded, color: AppColors.accentAmber),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New Broadcast Alert',
                            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Notify farmers of outbreaks or water advisories',
                            style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Alert Title',
                    hintText: 'e.g. Dissolved Oxygen Advisory',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Provide actionable steps for farmers...',
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedSeverity,
                  dropdownColor: AppColors.surfaceElevated,
                  decoration: const InputDecoration(labelText: 'Severity Level'),
                  items: ['low', 'medium', 'high', 'critical']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s.toUpperCase())))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedSeverity = val);
                  },
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final title = titleController.text.trim();
                      final desc = descController.text.trim();
                      if (title.isEmpty || desc.isEmpty) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter both a title and description.'),
                            backgroundColor: AppColors.accentDanger,
                          ),
                        );
                        return;
                      }
                      final auth = Provider.of<AuthProvider>(context, listen: false);
                      await _announcementRepo.addAnnouncement(
                        Announcement(
                          title: title,
                          description: desc,
                          severity: selectedSeverity,
                          createdBy: auth.currentUser?.id,
                          creatorName: auth.currentUser?.fullName ?? DatabaseHelper.demoVetName,
                        ),
                      );
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                      await _loadVetOverview();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Announcement published to farmer dashboards.'),
                            backgroundColor: AppColors.accentEmerald,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('Broadcast Announcement'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentEmerald),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    titleController.dispose();
    descController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accentEmerald));
    }

    return RefreshIndicator(
      onRefresh: _loadVetOverview,
      color: AppColors.accentEmerald,
      backgroundColor: AppColors.surfaceElevated,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF065F46), Color(0xFF064E3B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.accentEmerald.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.accentEmerald.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.medical_services_rounded,
                      color: Color(0xFF6EE7B7),
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Veterinary Command',
                          style: GoogleFonts.poppins(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Monitor pond health, water metrics & farmer chats',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFFA7F3D0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _showCreateAnnouncementModal,
                icon: const Icon(Icons.add_alert_rounded, size: 20),
                label: const Text('Broadcast Alert / Announcement'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentAmber,
                  foregroundColor: const Color(0xFF1E1B18),
                ),
              ),
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    title: 'Total Ponds',
                    value: '$_totalPonds',
                    icon: Icons.water_rounded,
                    color: AppColors.accentCyan,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MetricTile(
                    title: 'Total Fish',
                    value: NumberFormat.decimalPattern().format(_totalFish),
                    icon: Icons.phishing_rounded,
                    color: AppColors.accentPurple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    title: 'Biomass',
                    value: '${_totalBiomass.toStringAsFixed(0)} kg',
                    icon: Icons.scale_rounded,
                    color: AppColors.accentAmber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MetricTile(
                    title: 'Water Tests',
                    value: '$_waterReadingCount',
                    icon: Icons.science_rounded,
                    color: AppColors.accentEmerald,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            if (_waterReadingCount > 0) ...[
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'Average Water Quality',
                      subtitle: 'Aggregated across monitored ponds',
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildGaugeItem(
                          'pH',
                          _avgPh.toStringAsFixed(1),
                          (_avgPh / 14).clamp(0.0, 1.0),
                          AppColors.accentCyan,
                        ),
                        _buildGaugeItem(
                          'Temp °C',
                          '${_avgTemp.toStringAsFixed(1)}°',
                          (_avgTemp / 40).clamp(0.0, 1.0),
                          AppColors.accentAmber,
                        ),
                        _buildGaugeItem(
                          'O₂ mg/L',
                          _avgOxygen.toStringAsFixed(1),
                          (_avgOxygen / 10).clamp(0.0, 1.0),
                          AppColors.accentEmerald,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],

            const SectionHeader(
              title: 'Pond Health Summary',
              subtitle: 'Auto-flagged from latest water quality readings',
            ),
            const SizedBox(height: 12),
            ..._pondSummaries.map(_buildPondHealthCard),

            if (_announcements.isNotEmpty) ...[
              const SizedBox(height: 12),
              SectionHeader(
                title: 'Recent Broadcasts',
                subtitle: '${_announcements.length} active alert${_announcements.length == 1 ? '' : 's'}',
              ),
              const SizedBox(height: 12),
              ..._announcements.take(3).map((ann) {
                final color = switch (ann.severity.toLowerCase()) {
                  'critical' || 'high' => AppColors.accentDanger,
                  'medium' => AppColors.accentAmber,
                  _ => AppColors.accentEmerald,
                };
                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  borderColor: color.withValues(alpha: 0.25),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ann.title,
                              style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                          StatusPill(label: ann.severity.toUpperCase(), color: color),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        ann.description,
                        style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGaugeItem(String title, String value, double percent, Color color) {
    return Column(
      children: [
        SizedBox(
          width: 72,
          height: 72,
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
                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(title, style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildPondHealthCard(Map<String, dynamic> summary) {
    final Pond pond = summary['pond'];
    final List<FishStock> stocks = summary['stocks'];
    final WaterQualityReading? wq = summary['latestReading'];
    final int fishCount = summary['fishCount'];
    final double biomass = summary['biomass'];

    Color healthColor = AppColors.accentEmerald;
    String healthLabel = 'HEALTHY';

    if (wq != null) {
      if (wq.ph < 6.0 || wq.ph > 9.0 || wq.dissolvedOxygen < 4.0) {
        healthColor = AppColors.accentDanger;
        healthLabel = 'CRITICAL';
      } else if (wq.ph < 6.5 || wq.ph > 8.5 || wq.dissolvedOxygen < 5.0 || wq.temperature > 32) {
        healthColor = AppColors.accentAmber;
        healthLabel = 'ATTENTION';
      }
    } else {
      healthColor = AppColors.textMuted;
      healthLabel = 'NO DATA';
    }

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      borderColor: healthColor.withValues(alpha: 0.32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: healthColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.water_drop_rounded, color: healthColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pond.name,
                      style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      pond.location,
                      style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              StatusPill(label: healthLabel, color: healthColor),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: [
              _buildMiniStat(Icons.phishing_rounded, '$fishCount pcs', 'Stock'),
              _buildMiniStat(Icons.scale_rounded, '${biomass.toStringAsFixed(0)} kg', 'Biomass'),
              if (wq != null) ...[
                _buildMiniStat(Icons.thermostat_rounded, '${wq.temperature.toStringAsFixed(1)}°C', 'Temp'),
                _buildMiniStat(Icons.water_rounded, 'pH ${wq.ph.toStringAsFixed(1)}', 'pH'),
                _buildMiniStat(Icons.bubble_chart_rounded, '${wq.dissolvedOxygen.toStringAsFixed(1)} mg/L', 'O₂'),
              ],
            ],
          ),
          if (stocks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: stocks
                  .map((s) => StatusPill(
                        label: '${s.species} (${s.quantity})',
                        color: AppColors.accentCyan,
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 17, color: AppColors.textSecondary),
        const SizedBox(height: 3),
        Text(value, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700)),
        Text(label, style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }
}

// ==========================================
// 2. VET ANALYTICS TAB
// ==========================================
class _VetAnalyticsTab extends StatefulWidget {
  const _VetAnalyticsTab();

  @override
  State<_VetAnalyticsTab> createState() => _VetAnalyticsTabState();
}

class _VetAnalyticsTabState extends State<_VetAnalyticsTab> {
  final PondRepository _pondRepo = PondRepository();
  final StockRepository _stockRepo = StockRepository();
  final WaterQualityRepository _wqRepo = WaterQualityRepository();

  bool _isLoading = true;
  List<WaterQualityReading> _allReadings = [];
  Map<String, double> _speciesBiomass = {};
  Map<String, int> _pondFishCount = {};

  final List<Color> _chartColors = const [
    AppColors.accentCyan,
    AppColors.accentPurple,
    AppColors.accentAmber,
    AppColors.accentEmerald,
    AppColors.accentPink,
    AppColors.accentDanger,
  ];

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    try {
      final ponds = await _pondRepo.getByFarmerId('');
      final biomassMap = <String, double>{};
      final fishMap = <String, int>{};
      final allReadings = <WaterQualityReading>[];

      for (final p in ponds) {
        if (p.id == null) continue;
        final stocks = await _stockRepo.getByPondId(p.id!);
        final readings = await _wqRepo.getByPondId(p.id!, limit: 20);
        allReadings.addAll(readings);

        int pondCount = 0;
        for (final s in stocks) {
          biomassMap[s.species] =
              (biomassMap[s.species] ?? 0) + (s.quantity * s.averageWeight);
          pondCount += s.quantity;
        }
        fishMap[p.name] = pondCount;
      }

      if (mounted) {
        setState(() {
          _allReadings = allReadings..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
          _speciesBiomass = biomassMap;
          _pondFishCount = fishMap;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('VetAnalytics error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accentEmerald));
    }

    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      color: AppColors.accentEmerald,
      backgroundColor: AppColors.surfaceElevated,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Water Quality Trends',
                    subtitle: 'pH, temperature & dissolved oxygen over time',
                  ),
                  const SizedBox(height: 18),
                  if (_allReadings.isNotEmpty)
                    SizedBox(height: 220, child: LineChart(_buildWaterTrendData()))
                  else
                    const Center(child: Text('No water quality data yet.')),
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16,
                    children: [
                      _buildLegendItem('pH', AppColors.accentCyan),
                      _buildLegendItem('Temp °C', AppColors.accentAmber),
                      _buildLegendItem('O₂ mg/L', AppColors.accentEmerald),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Species Biomass Distribution',
                    subtitle: 'Proportional weight across stocked species',
                  ),
                  const SizedBox(height: 18),
                  if (_speciesBiomass.isNotEmpty) ...[
                    SizedBox(
                      height: 200,
                      child: PieChart(
                        PieChartData(
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 3,
                          centerSpaceRadius: 42,
                          sections: _buildPieSections(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: _speciesBiomass.entries
                          .toList()
                          .asMap()
                          .entries
                          .map((entry) => _buildLegendItem(
                                '${entry.value.key} (${entry.value.value.toStringAsFixed(0)} kg)',
                                _chartColors[entry.key % _chartColors.length],
                              ))
                          .toList(),
                    ),
                  ] else
                    const Center(child: Text('No stock data registered yet.')),
                ],
              ),
            ),
            const SizedBox(height: 18),

            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Fish Count Per Pond',
                    subtitle: 'Headcount distribution by unit',
                  ),
                  const SizedBox(height: 18),
                  if (_pondFishCount.isNotEmpty)
                    SizedBox(height: 210, child: BarChart(_buildBarData()))
                  else
                    const Center(child: Text('No pond data yet.')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  LineChartData _buildWaterTrendData() {
    final phSpots = <FlSpot>[];
    final tempSpots = <FlSpot>[];
    final doSpots = <FlSpot>[];

    for (var i = 0; i < _allReadings.length; i++) {
      final r = _allReadings[i];
      phSpots.add(FlSpot(i.toDouble(), r.ph));
      tempSpots.add(FlSpot(i.toDouble(), r.temperature));
      doSpots.add(FlSpot(i.toDouble(), r.dissolvedOxygen));
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: Colors.white.withValues(alpha: 0.08), strokeWidth: 1),
      ),
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 22,
            getTitlesWidget: (val, meta) {
              final idx = val.toInt();
              if (idx >= 0 && idx < _allReadings.length && (idx % 2 == 0)) {
                return Text(
                  DateFormat('d/M').format(_allReadings[idx].recordedAt),
                  style: GoogleFonts.poppins(fontSize: 9, color: AppColors.textMuted),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            getTitlesWidget: (val, meta) => Text(
              val.toInt().toString(),
              style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted),
            ),
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        _buildLine(phSpots, AppColors.accentCyan),
        _buildLine(tempSpots, AppColors.accentAmber),
        _buildLine(doSpots, AppColors.accentEmerald),
      ],
    );
  }

  LineChartBarData _buildLine(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      color: color,
      barWidth: 2.8,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: true),
      belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.08)),
    );
  }

  List<PieChartSectionData> _buildPieSections() {
    final entries = _speciesBiomass.entries.toList();
    final total = entries.fold<double>(0, (sum, e) => sum + e.value);
    return List.generate(entries.length, (i) {
      final pct = total > 0 ? (entries[i].value / total * 100).toStringAsFixed(0) : '0';
      return PieChartSectionData(
        color: _chartColors[i % _chartColors.length],
        value: entries[i].value,
        title: '$pct%',
        radius: 44,
        titleStyle: GoogleFonts.poppins(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      );
    });
  }

  BarChartData _buildBarData() {
    final entries = _pondFishCount.entries.toList();
    final maxCount = entries.fold<int>(0, (m, e) => e.value > m ? e.value : m);
    final maxY = maxCount > 0 ? maxCount.toDouble() * 1.2 : 10.0;

    return BarChartData(
      maxY: maxY,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: Colors.white.withValues(alpha: 0.06), strokeWidth: 1),
      ),
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32,
            getTitlesWidget: (val, meta) {
              final idx = val.toInt();
              if (idx >= 0 && idx < entries.length) {
                final shortName = entries[idx].key.split(' ').take(2).join(' ');
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    shortName,
                    style: GoogleFonts.poppins(fontSize: 9, color: AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 38,
            getTitlesWidget: (val, meta) => Text(
              val.toInt().toString(),
              style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted),
            ),
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      barGroups: List.generate(entries.length, (i) {
        final color = _chartColors[i % _chartColors.length];
        return BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: entries[i].value.toDouble(),
              color: color,
              width: 22,
              borderRadius: BorderRadius.circular(6),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: maxY,
                color: color.withValues(alpha: 0.08),
              ),
            ),
          ],
        );
      }),
    );
  }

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
        Text(label, style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}

// ==========================================
// 3. VET CHAT LIST TAB
// ==========================================
class _VetChatListTab extends StatefulWidget {
  const _VetChatListTab();

  @override
  State<_VetChatListTab> createState() => _VetChatListTabState();
}

class _VetChatListTabState extends State<_VetChatListTab> {
  final ChatRepository _chatRepo = ChatRepository();
  final UserRepository _userRepo = UserRepository();
  final TextEditingController _replyController = TextEditingController();

  bool _isLoading = true;
  Map<String, List<ChatMessage>> _conversationsBySender = {};
  Map<String, String> _userNames = {};
  String? _selectedConversation;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _loadChats() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final vetId = authProvider.currentUser?.id ?? DatabaseHelper.demoVetId;
      final messages = await _chatRepo.getMessages(vetId, isVet: true);
      final users = await _userRepo.getAllUsers();

      final names = <String, String>{};
      for (final u in users) {
        if (u.id != null) names[u.id!] = u.fullName;
      }

      final grouped = <String, List<ChatMessage>>{};
      for (final m in messages) {
        final farmerKey = m.senderId == vetId ? (m.receiverId ?? '') : m.senderId;
        if (farmerKey.isEmpty || farmerKey == vetId) continue;
        grouped.putIfAbsent(farmerKey, () => []).add(m);
      }

      if (mounted) {
        setState(() {
          _userNames = names;
          _conversationsBySender = grouped;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('VetChat error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _displayFarmerName(String farmerId) {
    final resolved = _userNames[farmerId];
    if (resolved != null && resolved.isNotEmpty) return resolved;
    final short = farmerId.length > 8 ? farmerId.substring(0, 8) : farmerId;
    return 'Farmer ($short)';
  }

  Future<void> _sendReply(String farmerId) async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final vetId = authProvider.currentUser?.id ?? DatabaseHelper.demoVetId;

    try {
      await _chatRepo.sendTextMessage(vetId, text, receiverId: farmerId);
      _replyController.clear();
      await _loadChats();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.accentDanger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accentEmerald));
    }

    if (_selectedConversation != null) {
      return _buildConversationView(_selectedConversation!);
    }

    return RefreshIndicator(
      onRefresh: _loadChats,
      color: AppColors.accentEmerald,
      backgroundColor: AppColors.surfaceElevated,
      child: _conversationsBySender.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                EmptyStateCard(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'No farmer conversations yet',
                  description: 'Farmers will appear here when they send a question or disease referral.',
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 36),
              itemCount: _conversationsBySender.length,
              itemBuilder: (context, index) {
                final farmerId = _conversationsBySender.keys.elementAt(index);
                final messages = _conversationsBySender[farmerId]!;
                final lastMsg = messages.last;
                final farmerName = _displayFarmerName(farmerId);

                return InkWell(
                  onTap: () => setState(() => _selectedConversation = farmerId),
                  borderRadius: BorderRadius.circular(20),
                  child: GlassCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    borderRadius: 20,
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.accentCyan.withValues(alpha: 0.18),
                          child: Text(
                            farmerName[0].toUpperCase(),
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              color: AppColors.accentCyan,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                farmerName,
                                style: GoogleFonts.poppins(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                lastMsg.content ?? 'Shared an image',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              DateFormat('HH:mm').format(lastMsg.timestamp),
                              style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 4),
                            StatusPill(
                              label: '${messages.length}',
                              color: AppColors.accentEmerald,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildConversationView(String farmerId) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final vetId = authProvider.currentUser?.id ?? DatabaseHelper.demoVetId;
    final messages = _conversationsBySender[farmerId] ?? [];
    final farmerName = _displayFarmerName(farmerId);

    return Column(
      children: [
        GlassCard(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          borderRadius: 18,
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                onPressed: () => setState(() => _selectedConversation = null),
              ),
              CircleAvatar(
                backgroundColor: AppColors.accentCyan.withValues(alpha: 0.18),
                radius: 18,
                child: Text(
                  farmerName[0].toUpperCase(),
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentCyan,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      farmerName,
                      style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${messages.length} messages',
                      style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final msg = messages[index];
              final isMe = msg.senderId == vetId;

              return Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                  decoration: BoxDecoration(
                    color: isMe
                        ? AppColors.accentEmerald.withValues(alpha: 0.24)
                        : AppColors.surfaceElevated,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isMe ? 18 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 18),
                    ),
                    border: Border.all(
                      color: isMe
                          ? AppColors.accentEmerald.withValues(alpha: 0.45)
                          : AppColors.border,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMe ? 'You (Vet)' : farmerName,
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isMe ? AppColors.accentEmerald : AppColors.accentCyan,
                        ),
                      ),
                      const SizedBox(height: 5),
                      if (msg.imageUrl != null && msg.imageUrl!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: msg.imageUrl!.startsWith('local:')
                                ? Image.file(
                                    File(msg.imageUrl!.replaceFirst('local:', '')),
                                    height: 150,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.broken_image_rounded,
                                      size: 40,
                                      color: AppColors.textMuted,
                                    ),
                                  )
                                : CachedNetworkImage(
                                    imageUrl: msg.imageUrl!,
                                    height: 150,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => const SizedBox(
                                      height: 120,
                                      child: Center(child: CircularProgressIndicator()),
                                    ),
                                    errorWidget: (_, __, ___) => const Icon(
                                      Icons.broken_image_rounded,
                                      size: 40,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                          ),
                        ),
                      Text(
                        msg.content ?? '',
                        style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.white, height: 1.35),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('HH:mm').format(msg.timestamp),
                        style: GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _replyController,
                    onSubmitted: (_) => _sendReply(farmerId),
                    decoration: const InputDecoration(
                      hintText: 'Reply to farmer...',
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.accentEmerald,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: () => _sendReply(farmerId),
                    icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
