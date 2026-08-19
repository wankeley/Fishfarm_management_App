import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../providers/auth_provider.dart';
import '../repositories/pond_repository.dart';
import '../repositories/stock_repository.dart';
import '../repositories/water_quality_repository.dart';
import '../repositories/chat_repository.dart';
import '../models/pond_model.dart';
import '../models/fish_stock_model.dart';
import '../models/water_quality_model.dart';
import '../models/chat_message_model.dart';
import '../models/announcement_model.dart';
import '../repositories/announcement_repository.dart';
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
    final List<Widget> screens = [
      const _VetOverviewTab(),
      const _VetAnalyticsTab(),
      const _VetChatListTab(),
    ];

    return Scaffold(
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
                color: const Color(0xFF10B981).withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
              ),
              child: const Icon(Icons.medical_services_rounded, color: Color(0xFF10B981), size: 22),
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
          PopupMenuButton<String>(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: const Icon(Icons.person_rounded, color: Colors.white, size: 20),
            ),
            color: const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                    const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
                    const SizedBox(width: 10),
                    Text('Sign Out', style: GoogleFonts.poppins(color: Colors.redAccent, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF0F172A),
        indicatorColor: const Color(0xFF10B981).withValues(alpha: 0.2),
        height: 70,
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_rounded, color: Colors.white60),
            selectedIcon: Icon(Icons.dashboard_rounded, color: Color(0xFF10B981)),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_rounded, color: Colors.white60),
            selectedIcon: Icon(Icons.insights_rounded, color: Color(0xFF10B981)),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_rounded, color: Colors.white60),
            selectedIcon: Icon(Icons.chat_rounded, color: Color(0xFF10B981)),
            label: 'Chats',
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 1. VET OVERVIEW TAB — Summary Cards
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

  @override
  void initState() {
    super.initState();
    _loadVetOverview();
  }

  Future<void> _loadVetOverview() async {
    setState(() => _isLoading = true);
    try {
      // Fetch all ponds (vet can see all farmers — using a broad query)
      final ponds = await _pondRepo.getByFarmerId(''); // Empty string to get all
      _totalPonds = ponds.length;

      int totalFish = 0;
      double totalBiomass = 0;
      double phSum = 0, tempSum = 0, oxygenSum = 0;
      int wqCount = 0;
      List<Map<String, dynamic>> summaries = [];

      for (var pond in ponds) {
        if (pond.id == null) continue;
        final stocks = await _stockRepo.getByPondId(pond.id!);
        final wqReadings = await _wqRepo.getByPondId(pond.id!, limit: 5);

        int pondFish = 0;
        double pondBiomass = 0;
        for (var s in stocks) {
          pondFish += s.quantity;
          pondBiomass += s.quantity * s.averageWeight;
        }
        totalFish += pondFish;
        totalBiomass += pondBiomass;

        for (var r in wqReadings) {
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

      _totalFish = totalFish;
      _totalBiomass = totalBiomass;
      _waterReadingCount = wqCount;
      if (wqCount > 0) {
        _avgPh = phSum / wqCount;
        _avgTemp = tempSum / wqCount;
        _avgOxygen = oxygenSum / wqCount;
      }
      _pondSummaries = summaries;
    } catch (e) {
      debugPrint('VetOverview error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showCreateAnnouncementModal() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    String selectedSeverity = 'medium';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              top: 24,
              left: 24,
              right: 24,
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
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.campaign_rounded, color: Color(0xFFF59E0B)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('New Alert', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                            Text('Broadcast outbreak or announcement', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: titleController,
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Title',
                      labelStyle: GoogleFonts.poppins(color: Colors.white60),
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Description',
                      labelStyle: GoogleFonts.poppins(color: Colors.white60),
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Severity', style: GoogleFonts.poppins(fontSize: 13, color: Colors.white)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedSeverity,
                    dropdownColor: const Color(0xFF1E293B),
                    style: GoogleFonts.poppins(color: Colors.white),
                    items: ['low', 'medium', 'high', 'critical'].map((s) => DropdownMenuItem(
                      value: s,
                      child: Text(s.toUpperCase(), style: GoogleFonts.poppins()),
                    )).toList(),
                    onChanged: (val) => setModalState(() => selectedSeverity = val!),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () async {
                        final auth = Provider.of<AuthProvider>(context, listen: false);
                        final ann = Announcement(
                          title: titleController.text,
                          description: descController.text,
                          severity: selectedSeverity,
                          createdBy: auth.currentUser?.id,
                          creatorName: auth.currentUser?.fullName,
                        );
                        await _announcementRepo.addAnnouncement(ann);
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Announcement created successfully.')));
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('Broadcast Announcement', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)));
    }

    return RefreshIndicator(
      onRefresh: _loadVetOverview,
      color: const Color(0xFF10B981),
      backgroundColor: const Color(0xFF0F172A),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF065F46), Color(0xFF064E3B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(Icons.medical_services_rounded, color: Color(0xFF6EE7B7), size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Veterinary Dashboard',
                          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        Text(
                          'Monitor fish health, water quality & farmer activity',
                          style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6EE7B7)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Create Announcement Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _showCreateAnnouncementModal,
                icon: const Icon(Icons.add_alert_rounded, size: 20),
                label: Text('Broadcast Alert / Announcement', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Stat Cards Row 1
            Row(
              children: [
                Expanded(child: _buildStatCard('Total Ponds', '$_totalPonds', Icons.water_rounded, const Color(0xFF06B6D4))),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard('Total Fish', '$_totalFish', Icons.phishing_rounded, const Color(0xFF8B5CF6))),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildStatCard('Biomass', '${_totalBiomass.toStringAsFixed(1)} kg', Icons.scale_rounded, const Color(0xFFF59E0B))),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard('Water Tests', '$_waterReadingCount', Icons.science_rounded, const Color(0xFF10B981))),
              ],
            ),
            const SizedBox(height: 20),

            // Average Water Quality
            if (_waterReadingCount > 0)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Average Water Quality', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text('Across all monitored ponds', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60)),
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.spaceAround,
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        _buildGaugeItem('pH', _avgPh.toStringAsFixed(1), (_avgPh / 10).clamp(0, 1), const Color(0xFF06B6D4)),
                        _buildGaugeItem('Temp °C', '${_avgTemp.toStringAsFixed(1)}°', (_avgTemp / 40).clamp(0, 1), const Color(0xFFF59E0B)),
                        _buildGaugeItem('O₂ mg/L', _avgOxygen.toStringAsFixed(1), (_avgOxygen / 10).clamp(0, 1), const Color(0xFF10B981)),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // Per-Pond Health Summary
            Text('Pond Health Summary', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 12),
            ..._pondSummaries.map((summary) => _buildPondHealthCard(summary)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.80),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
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
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(value, style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
          Text(title, style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60)),
        ],
      ),
    );
  }

  Widget _buildGaugeItem(String title, String value, double percent, Color color) {
    return Column(
      children: [
        SizedBox(
          width: 70,
          height: 70,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: percent,
                strokeWidth: 7,
                backgroundColor: color.withValues(alpha: 0.15),
                color: color,
              ),
              Center(
                child: Text(value, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(title, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white70)),
      ],
    );
  }

  Widget _buildPondHealthCard(Map<String, dynamic> summary) {
    final Pond pond = summary['pond'];
    final List<FishStock> stocks = summary['stocks'];
    final WaterQualityReading? wq = summary['latestReading'];
    final int fishCount = summary['fishCount'];
    final double biomass = summary['biomass'];

    Color healthColor = const Color(0xFF10B981);
    String healthLabel = 'HEALTHY';

    if (wq != null) {
      if (wq.ph < 6.0 || wq.ph > 9.0 || wq.dissolvedOxygen < 4.0) {
        healthColor = Colors.redAccent;
        healthLabel = 'CRITICAL';
      } else if (wq.ph < 6.5 || wq.ph > 8.5 || wq.dissolvedOxygen < 5.0 || wq.temperature > 32) {
        healthColor = const Color(0xFFF59E0B);
        healthLabel = 'ATTENTION';
      }
    } else {
      healthColor = Colors.white38;
      healthLabel = 'NO DATA';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: healthColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: healthColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.water_drop_rounded, color: healthColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pond.name, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text(pond.location, style: GoogleFonts.poppins(fontSize: 11, color: Colors.white60)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: healthColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: healthColor.withValues(alpha: 0.4)),
                ),
                child: Text(healthLabel, style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: healthColor)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withValues(alpha: 0.08)),
          const SizedBox(height: 10),

          Wrap(
            spacing: 20,
            runSpacing: 12,
            children: [
              _buildMiniStat(Icons.phishing_rounded, '$fishCount pcs', 'Stock'),
              _buildMiniStat(Icons.scale_rounded, '${biomass.toStringAsFixed(1)} kg', 'Biomass'),
              if (wq != null) ...[
                _buildMiniStat(Icons.thermostat_rounded, '${wq.temperature.toStringAsFixed(1)}°C', 'Temp'),
                _buildMiniStat(Icons.water_rounded, 'pH ${wq.ph.toStringAsFixed(1)}', 'pH'),
                _buildMiniStat(Icons.bubble_chart_rounded, '${wq.dissolvedOxygen.toStringAsFixed(1)} mg/L', 'O₂'),
              ],
            ],
          ),

          if (stocks.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Species:', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white54)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: stocks.map((s) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF06B6D4).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${s.species} (${s.quantity})',
                  style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF06B6D4)),
                ),
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 18, color: Colors.white54),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
        Text(label, style: GoogleFonts.poppins(fontSize: 10, color: Colors.white38)),
      ],
    );
  }
}

// ==========================================
// 2. VET ANALYTICS TAB — Charts & Trends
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

  final List<Color> _chartColors = [
    const Color(0xFF06B6D4),
    const Color(0xFF8B5CF6),
    const Color(0xFFF59E0B),
    const Color(0xFF10B981),
    const Color(0xFFEC4899),
    const Color(0xFFEF4444),
  ];

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);
    try {
      final ponds = await _pondRepo.getByFarmerId('');
      Map<String, double> biomassMap = {};
      Map<String, int> fishMap = {};
      List<WaterQualityReading> allReadings = [];

      for (var p in ponds) {
        if (p.id == null) continue;
        final stocks = await _stockRepo.getByPondId(p.id!);
        final readings = await _wqRepo.getByPondId(p.id!, limit: 20);
        allReadings.addAll(readings);

        int pondCount = 0;
        for (var s in stocks) {
          biomassMap[s.species] = (biomassMap[s.species] ?? 0) + (s.quantity * s.averageWeight);
          pondCount += s.quantity;
        }
        fishMap[p.name] = pondCount;
      }

      _allReadings = allReadings..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
      _speciesBiomass = biomassMap;
      _pondFishCount = fishMap;
    } catch (e) {
      debugPrint('VetAnalytics error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)));
    }

    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      color: const Color(0xFF10B981),
      backgroundColor: const Color(0xFF0F172A),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Water Quality Trend Chart
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Water Quality Trends', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  Text('pH, Temperature, & Dissolved Oxygen across all ponds', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60)),
                  const SizedBox(height: 20),
                  if (_allReadings.isNotEmpty)
                    SizedBox(
                      height: 220,
                      child: LineChart(_buildWaterTrendData()),
                    )
                  else
                    Container(
                      height: 140,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text('No water quality data yet.', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white54)),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.spaceAround,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _buildLegendItem('pH', const Color(0xFF06B6D4)),
                      _buildLegendItem('Temp °C', const Color(0xFFF59E0B)),
                      _buildLegendItem('O₂ mg/L', const Color(0xFF10B981)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Species Biomass Pie Chart
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Species Biomass Distribution', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  Text('Weight distribution across all species', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60)),
                  const SizedBox(height: 20),
                  if (_speciesBiomass.isNotEmpty) ...[
                    SizedBox(
                      height: 200,
                      child: PieChart(
                        PieChartData(
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 3,
                          centerSpaceRadius: 40,
                          sections: _buildPieSections(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: _speciesBiomass.entries.toList().asMap().entries.map((entry) {
                        final color = _chartColors[entry.key % _chartColors.length];
                        return _buildLegendItem('${entry.value.key} (${entry.value.value.toStringAsFixed(0)} kg)', color);
                      }).toList(),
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
                        child: Text('No stock data registered yet.', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white54)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Fish Count Per Pond Bar Chart
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Fish Per Pond', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  Text('Total fish count per registered pond', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60)),
                  const SizedBox(height: 20),
                  if (_pondFishCount.isNotEmpty)
                    SizedBox(
                      height: 200,
                      child: BarChart(_buildBarData()),
                    )
                  else
                    Container(
                      height: 140,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text('No pond data yet.', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white54)),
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

  LineChartData _buildWaterTrendData() {
    final phSpots = <FlSpot>[];
    final tempSpots = <FlSpot>[];
    final doSpots = <FlSpot>[];

    for (int i = 0; i < _allReadings.length; i++) {
      final r = _allReadings[i];
      phSpots.add(FlSpot(i.toDouble(), r.ph));
      tempSpots.add(FlSpot(i.toDouble(), r.temperature));
      doSpots.add(FlSpot(i.toDouble(), r.dissolvedOxygen));
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (value) => FlLine(color: Colors.white.withValues(alpha: 0.08), strokeWidth: 1),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 22,
            getTitlesWidget: (val, meta) {
              final idx = val.toInt();
              if (idx >= 0 && idx < _allReadings.length && idx % 3 == 0) {
                return Text(DateFormat('d/M').format(_allReadings[idx].recordedAt),
                    style: GoogleFonts.poppins(fontSize: 9, color: Colors.white38));
              }
              return const SizedBox.shrink();
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32,
            getTitlesWidget: (val, meta) =>
                Text(val.toInt().toString(), style: GoogleFonts.poppins(fontSize: 10, color: Colors.white38)),
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        _buildLine(phSpots, const Color(0xFF06B6D4)),
        _buildLine(tempSpots, const Color(0xFFF59E0B)),
        _buildLine(doSpots, const Color(0xFF10B981)),
      ],
    );
  }

  LineChartBarData _buildLine(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      color: color,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: true),
      belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.1)),
    );
  }

  List<PieChartSectionData> _buildPieSections() {
    final entries = _speciesBiomass.entries.toList();
    final total = entries.fold(0.0, (sum, e) => sum + e.value);
    return List.generate(entries.length, (i) {
      final pct = total > 0 ? (entries[i].value / total * 100).toStringAsFixed(0) : '0';
      final color = _chartColors[i % _chartColors.length];
      return PieChartSectionData(
        color: color,
        value: entries[i].value,
        title: '$pct%',
        radius: 45,
        titleStyle: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    });
  }

  BarChartData _buildBarData() {
    final entries = _pondFishCount.entries.toList();
    return BarChartData(
      barTouchData: BarTouchData(enabled: true),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (val) => FlLine(color: Colors.white.withValues(alpha: 0.06), strokeWidth: 1),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (val, meta) {
              final idx = val.toInt();
              if (idx >= 0 && idx < entries.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(entries[idx].key, style: GoogleFonts.poppins(fontSize: 9, color: Colors.white54), overflow: TextOverflow.ellipsis),
                );
              }
              return const SizedBox.shrink();
            },
            reservedSize: 30,
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            getTitlesWidget: (val, meta) =>
                Text(val.toInt().toString(), style: GoogleFonts.poppins(fontSize: 10, color: Colors.white38)),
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
              width: 20,
              borderRadius: BorderRadius.circular(6),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble() * 1.2,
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
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white70)),
      ],
    );
  }
}

// ==========================================
// 3. VET CHAT LIST TAB — Farmer Conversations
// ==========================================
class _VetChatListTab extends StatefulWidget {
  const _VetChatListTab();

  @override
  State<_VetChatListTab> createState() => _VetChatListTabState();
}

class _VetChatListTabState extends State<_VetChatListTab> {
  final ChatRepository _chatRepo = ChatRepository();
  bool _isLoading = true;
  Map<String, List<ChatMessage>> _conversationsBySender = {};
  String? _selectedConversation;
  final TextEditingController _replyController = TextEditingController();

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
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final vetId = authProvider.currentUser?.id ?? 'vet-001';
      final messages = await _chatRepo.getMessages(vetId, isVet: true);

      // Group messages by the non-vet user
      Map<String, List<ChatMessage>> grouped = {};
      for (var m in messages) {
        final farmerKey = m.senderId == vetId ? (m.receiverId ?? 'unknown') : m.senderId;
        if (farmerKey == vetId) continue;
        grouped.putIfAbsent(farmerKey, () => []).add(m);
      }

      _conversationsBySender = grouped;
    } catch (e) {
      debugPrint('VetChat error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendReply(String farmerId) async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final vetId = authProvider.currentUser?.id ?? 'vet-001';

    try {
      await _chatRepo.sendTextMessage(vetId, text);
      _replyController.clear();
      _loadChats();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)));
    }

    if (_selectedConversation != null) {
      return _buildConversationView(_selectedConversation!);
    }

    return RefreshIndicator(
      onRefresh: _loadChats,
      color: const Color(0xFF10B981),
      backgroundColor: const Color(0xFF0F172A),
      child: _conversationsBySender.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 48, color: Colors.white24),
                  const SizedBox(height: 12),
                  Text('No farmer conversations yet.', style: GoogleFonts.poppins(fontSize: 14, color: Colors.white54)),
                  Text('Farmers will appear here when they send messages.', style: GoogleFonts.poppins(fontSize: 12, color: Colors.white38)),
                ],
              ),
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
              itemCount: _conversationsBySender.length,
              itemBuilder: (context, index) {
                final farmerId = _conversationsBySender.keys.elementAt(index);
                final messages = _conversationsBySender[farmerId]!;
                final lastMsg = messages.last;

                return InkWell(
                  onTap: () => setState(() => _selectedConversation = farmerId),
                  borderRadius: BorderRadius.circular(20),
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
                        CircleAvatar(
                          backgroundColor: const Color(0xFF06B6D4).withValues(alpha: 0.2),
                          child: Text(
                            farmerId.isNotEmpty ? farmerId[0].toUpperCase() : 'F',
                            style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF06B6D4)),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Farmer ${farmerId.substring(0, farmerId.length > 8 ? 8 : farmerId.length)}...',
                                style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                lastMsg.content ?? 'Shared an image',
                                style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60),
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
                              style: GoogleFonts.poppins(fontSize: 11, color: Colors.white38),
                            ),
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${messages.length}',
                                style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF10B981)),
                              ),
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
    final vetId = authProvider.currentUser?.id ?? 'vet-001';
    final messages = _conversationsBySender[farmerId] ?? [];

    return Column(
      children: [
        // Chat header with back button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white70, size: 20),
                onPressed: () => setState(() => _selectedConversation = null),
              ),
              CircleAvatar(
                backgroundColor: const Color(0xFF06B6D4).withValues(alpha: 0.2),
                radius: 18,
                child: Text(farmerId[0].toUpperCase(), style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF06B6D4))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Farmer Chat',
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
          ),
        ),

        // Messages
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final msg = messages[index];
              // Ensure we are comparing correctly against the logged in Vet ID
              final isMe = msg.senderId == vetId;
              
              return Align(
                alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                  decoration: BoxDecoration(
                    color: isMe
                        ? const Color(0xFF10B981).withValues(alpha: 0.3)
                        : const Color(0xFF1E293B).withValues(alpha: 0.95),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: isMe ? const Radius.circular(18) : const Radius.circular(4),
                      bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(18),
                    ),
                    border: Border.all(
                      color: isMe 
                          ? const Color(0xFF10B981).withValues(alpha: 0.5)
                          : Colors.white.withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isMe)
                            Icon(Icons.person, size: 14, color: Colors.white70),
                          if (!isMe) const SizedBox(width: 4),
                          Text(
                            isMe ? 'You (Vet)' : 'Farmer',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isMe ? const Color(0xFF10B981) : Colors.white70,
                            ),
                          ),
                          if (isMe) const SizedBox(width: 4),
                          if (isMe)
                            Icon(Icons.support_agent_rounded, size: 14, color: const Color(0xFF10B981)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        msg.content ?? '', 
                        style: GoogleFonts.poppins(
                          fontSize: 13, 
                          color: Colors.white,
                          fontWeight: isMe ? FontWeight.w500 : FontWeight.w400,
                        )
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('HH:mm').format(msg.timestamp),
                        style: GoogleFonts.poppins(
                          fontSize: 10, 
                          color: isMe ? Colors.white70 : Colors.white38
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Reply Input
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _replyController,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Reply to farmer...',
                    hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 14),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: () => _sendReply(farmerId),
                icon: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
