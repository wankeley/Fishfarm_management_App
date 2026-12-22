import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../database/database_helper.dart';
import '../../models/fish_stock_model.dart';
import '../../models/pond_model.dart';
import '../../models/water_quality_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/pond_repository.dart';
import '../../repositories/stock_repository.dart';
import '../../repositories/water_quality_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import 'pond_form_screen.dart';

class PondListScreen extends StatefulWidget {
  final ValueNotifier<int>? refreshNotifier;
  final VoidCallback? onDataChanged;

  const PondListScreen({
    super.key,
    this.refreshNotifier,
    this.onDataChanged,
  });

  @override
  State<PondListScreen> createState() => _PondListScreenState();
}

class _PondListScreenState extends State<PondListScreen> {
  final PondRepository _pondRepository = PondRepository();
  final StockRepository _stockRepository = StockRepository();
  final WaterQualityRepository _wqRepository = WaterQualityRepository();

  List<Pond> _ponds = [];
  Map<String, List<FishStock>> _pondStocks = {};
  Map<String, WaterQualityReading?> _latestWaterReadings = {};
  PondType? _filterType;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    widget.refreshNotifier?.addListener(_loadPonds);
    _loadPonds();
  }

  @override
  void dispose() {
    widget.refreshNotifier?.removeListener(_loadPonds);
    super.dispose();
  }

  Future<void> _loadPonds() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final farmerId = authProvider.currentUser?.id ?? DatabaseHelper.demoFarmerId;
      final loadedPonds = await _pondRepository.getByFarmerId(farmerId);

      final Map<String, List<FishStock>> stocksMap = {};
      final Map<String, WaterQualityReading?> wqMap = {};
      for (final pond in loadedPonds) {
        if (pond.id != null) {
          stocksMap[pond.id!] = await _stockRepository.getByPondId(pond.id!);
          wqMap[pond.id!] = await _wqRepository.getLatestByPondId(pond.id!);
        }
      }

      if (mounted) {
        setState(() {
          _ponds = loadedPonds;
          _pondStocks = stocksMap;
          _latestWaterReadings = wqMap;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading ponds: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Pond> get _filteredPonds {
    if (_filterType == null) return _ponds;
    return _ponds.where((p) => p.type == _filterType).toList();
  }

  Future<void> _navigateToAddPond() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const PondFormScreen()),
    );
    if (result == true) {
      await _loadPonds();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _navigateToEditPond(Pond pond) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => PondFormScreen(pond: pond)),
    );
    if (result == true) {
      await _loadPonds();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _showAddStockBottomSheet([Pond? selectedPond]) async {
    if (_ponds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create a pond first before adding fish stock.'),
          backgroundColor: AppColors.accentAmber,
        ),
      );
      return;
    }

    final speciesController = TextEditingController(text: 'Nile Tilapia');
    final quantityController = TextEditingController(text: '1000');
    final weightController = TextEditingController(text: '0.25');
    final sourceController = TextEditingController(text: 'Local Hatchery');
    String selectedPondId = selectedPond?.id ?? _ponds.first.id!;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModalState) {
          final targetPond = _ponds.firstWhere(
            (p) => p.id == selectedPondId,
            orElse: () => _ponds.first,
          );

          return Padding(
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
                        child: const Icon(
                          Icons.phishing_rounded,
                          color: AppColors.accentCyan,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Add Fish Stock Batch',
                              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Persist new batch into ${targetPond.name}',
                              style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                    initialValue: selectedPondId,
                    dropdownColor: AppColors.surfaceElevated,
                    decoration: const InputDecoration(labelText: 'Target Pond'),
                    items: _ponds
                        .where((p) => p.id != null)
                        .map((p) => DropdownMenuItem<String>(
                              value: p.id!,
                              child: Text('${p.name} (${p.location})'),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setModalState(() => selectedPondId = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: speciesController,
                    decoration: const InputDecoration(
                      labelText: 'Fish Species',
                      hintText: 'e.g. Nile Tilapia, African Catfish',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: quantityController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Quantity (pcs)'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: weightController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Avg Weight (kg)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: sourceController,
                    decoration: const InputDecoration(
                      labelText: 'Hatchery Source',
                      hintText: 'e.g. Volta Aquaculture Hatchery',
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final quantity = int.tryParse(quantityController.text.trim()) ?? 0;
                        final weight = double.tryParse(weightController.text.trim()) ?? 0;
                        final species = speciesController.text.trim();
                        if (species.isEmpty || quantity <= 0 || weight <= 0) {
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            const SnackBar(
                              content: Text('Enter a valid species, quantity (>0), and weight (>0).'),
                              backgroundColor: AppColors.accentDanger,
                            ),
                          );
                          return;
                        }

                        await _stockRepository.addStock(
                          FishStock(
                            pondId: selectedPondId,
                            species: species,
                            quantity: quantity,
                            averageWeight: weight,
                            source: sourceController.text.trim().isEmpty
                                ? 'Local Hatchery'
                                : sourceController.text.trim(),
                            costPerUnit: 0.25,
                            dateAdded: DateTime.now(),
                          ),
                        );

                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                        await _loadPonds();
                        widget.onDataChanged?.call();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added $quantity $species to ${targetPond.name}.'),
                              backgroundColor: AppColors.accentEmerald,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 19),
                      label: const Text('Save Fish Batch'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    speciesController.dispose();
    quantityController.dispose();
    weightController.dispose();
    sourceController.dispose();
  }

  Future<void> _deleteStock(FishStock stock) async {
    if (stock.id == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Fish Batch?'),
        content: Text('Remove ${stock.quantity} ${stock.species} from this pond?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: AppColors.accentDanger)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _stockRepository.deleteStock(stock.id!);
      await _loadPonds();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _deletePond(Pond pond) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${pond.name}?'),
        content: const Text('This pond will be removed from your active list.'),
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

    if (confirm == true && pond.id != null) {
      await _pondRepository.deletePond(pond.id!);
      await _loadPonds();
      widget.onDataChanged?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${pond.name} deleted.')),
        );
      }
    }
  }

  Color _getPondTypeColor(PondType type) {
    return switch (type) {
      PondType.earthen => AppColors.accentPurple,
      PondType.concrete => AppColors.accentSky,
      PondType.lined => AppColors.accentCyan,
      PondType.tank => AppColors.accentEmerald,
    };
  }

  IconData _getPondTypeIcon(PondType type) {
    return switch (type) {
      PondType.earthen => Icons.landscape_rounded,
      PondType.concrete => Icons.foundation_rounded,
      PondType.lined => Icons.layers_rounded,
      PondType.tank => Icons.water_drop_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accentCyan));
    }

    final filtered = _filteredPonds;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: _loadPonds,
        color: AppColors.accentCyan,
        backgroundColor: AppColors.surfaceElevated,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
          children: [
            // Header Action Card
            GlassCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pond Units',
                          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${_ponds.length} active unit${_ponds.length == 1 ? '' : 's'} tracked',
                          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _navigateToAddPond,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New Pond'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => _showAddStockBottomSheet(),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: const Text('Add Fish Stock Batch'),
              ),
            ),
            const SizedBox(height: 14),

            // Filter Chips
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildFilterChip(null, 'All (${_ponds.length})'),
                  const SizedBox(width: 8),
                  ...PondType.values.map(
                    (type) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _buildFilterChip(
                        type,
                        type.name[0].toUpperCase() + type.name.substring(1),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (filtered.isEmpty)
              EmptyStateCard(
                icon: Icons.water_outlined,
                title: _filterType == null ? 'No ponds registered yet' : 'No ${_filterType!.name} ponds',
                description: _filterType == null
                    ? 'Add your first pond to begin tracking stock biomass and water readings.'
                    : 'Try selecting another pond type filter or create a new pond.',
                actionLabel: 'Create Pond',
                onAction: _navigateToAddPond,
              )
            else
              ...filtered.map(_buildPondCard),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(PondType? type, String label) {
    final isSelected = _filterType == type;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _filterType = type),
      selectedColor: AppColors.accentBlue.withValues(alpha: 0.35),
      side: BorderSide(
        color: isSelected ? AppColors.accentCyan : AppColors.border,
      ),
      labelStyle: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? AppColors.accentCyan : AppColors.textSecondary,
      ),
    );
  }

  Widget _buildPondCard(Pond pond) {
    final typeColor = _getPondTypeColor(pond.type);
    final typeIcon = _getPondTypeIcon(pond.type);
    final stocks = _pondStocks[pond.id] ?? [];
    final wq = _latestWaterReadings[pond.id];

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(typeIcon, color: typeColor, size: 25),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pond.name,
                      style: GoogleFonts.poppins(fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        StatusPill(label: pond.type.name.toUpperCase(), color: typeColor),
                        const SizedBox(width: 8),
                        const Icon(Icons.location_on_outlined, size: 13, color: AppColors.textMuted),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            pond.location,
                            style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textSecondary),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary),
                onSelected: (val) {
                  if (val == 'edit') _navigateToEditPond(pond);
                  if (val == 'delete') _deletePond(pond);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit Pond')),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete', style: TextStyle(color: AppColors.accentDanger)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSpecItem(Icons.square_foot_rounded, 'Area', '${pond.size} m²'),
              _buildSpecItem(Icons.height_rounded, 'Depth', '${pond.depth} m'),
              _buildSpecItem(Icons.waves_rounded, 'Volume', '${(pond.size * pond.depth).toStringAsFixed(0)} m³'),
            ],
          ),

          if (wq != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                StatusPill(
                  label: 'pH ${wq.ph.toStringAsFixed(1)}',
                  color: (wq.ph >= 6.5 && wq.ph <= 8.5)
                      ? AppColors.accentCyan
                      : AppColors.accentAmber,
                ),
                StatusPill(
                  label: '${wq.temperature.toStringAsFixed(1)}°C',
                  color: wq.temperature <= 31 ? AppColors.accentAmber : AppColors.accentDanger,
                ),
                StatusPill(
                  label: 'DO ${wq.dissolvedOxygen.toStringAsFixed(1)} mg/L',
                  color: wq.dissolvedOxygen >= 5.0 ? AppColors.accentEmerald : AppColors.accentDanger,
                ),
              ],
            ),
          ],

          if (stocks.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.canvas.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.phishing_rounded, size: 15, color: AppColors.accentCyan),
                      const SizedBox(width: 6),
                      Text(
                        'Stock Batches (${stocks.length})',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...stocks.map((stock) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stock.species,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${stock.quantity} pcs • ${stock.averageWeight} kg avg',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusPill(
                              label: '${(stock.quantity * stock.averageWeight).toStringAsFixed(0)} kg',
                              color: AppColors.accentEmerald,
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 17, color: AppColors.textMuted),
                              tooltip: 'Remove batch',
                              onPressed: () => _deleteStock(stock),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showAddStockBottomSheet(pond),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
                  label: const Text('Add Stock'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _navigateToEditPond(pond),
                  icon: const Icon(Icons.edit_rounded, size: 17),
                  label: const Text('Edit Pond'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSpecItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: AppColors.accentCyan, size: 19),
        const SizedBox(height: 4),
        Text(label, style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted)),
        Text(value, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
