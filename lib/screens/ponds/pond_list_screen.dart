import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/pond_model.dart';
import '../../models/fish_stock_model.dart';
import '../../repositories/pond_repository.dart';
import '../../repositories/stock_repository.dart';
import '../../providers/auth_provider.dart';
import 'pond_form_screen.dart';

class PondListScreen extends StatefulWidget {
  const PondListScreen({super.key});

  @override
  State<PondListScreen> createState() => _PondListScreenState();
}

class _PondListScreenState extends State<PondListScreen> {
  final PondRepository _pondRepository = PondRepository();
  final StockRepository _stockRepository = StockRepository();
  List<Pond> _ponds = [];
  Map<String, List<FishStock>> _pondStocks = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPonds();
  }

  Future<void> _loadPonds() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final farmerId = authProvider.currentUser?.id ?? '00000000-0000-0000-0000-000000000000';
      final loadedPonds = await _pondRepository.getByFarmerId(farmerId);
      _ponds = loadedPonds;

      final Map<String, List<FishStock>> stocksMap = {};
      for (var pond in _ponds) {
        if (pond.id != null) {
          final stocks = await _stockRepository.getByPondId(pond.id!);
          stocksMap[pond.id!] = stocks;
        }
      }
      _pondStocks = stocksMap;
    } catch (e) {
      debugPrint('Error loading ponds: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _navigateToAddPond() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PondFormScreen()),
    );
    if (result == true) {
      _loadPonds();
    }
  }

  void _navigateToEditPond(Pond pond) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => PondFormScreen(pond: pond)),
    );
    if (result == true) {
      _loadPonds();
    }
  }

  void _showAddStockBottomSheet([Pond? selectedPond]) {
    if (_ponds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please create a pond first before adding fish stock.'),
          backgroundColor: Colors.amber.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final speciesController = TextEditingController(text: 'Tilapia');
    final quantityController = TextEditingController(text: '1500');
    final weightController = TextEditingController(text: '0.25');
    String selectedPondId = selectedPond?.id ?? _ponds.first.id!;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final targetPond = _ponds.firstWhere(
            (p) => p.id == selectedPondId,
            orElse: () => _ponds.first,
          );

          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              top: 24,
              left: 24,
              right: 24,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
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
                          color: const Color(0xFF0284C7).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.phishing_rounded, color: Color(0xFF06B6D4), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Add Fish Stock Batch',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Log new fish batch into target pond',
                              style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // SELECT POND FROM CREATED PONDS DROPDOWN
                  Text('Select Target Pond', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: selectedPondId,
                    dropdownColor: const Color(0xFF0F172A),
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    items: _ponds.map((p) {
                      return DropdownMenuItem<String>(
                        value: p.id,
                        child: Text(
                          '${p.name} (${p.location})',
                          style: GoogleFonts.poppins(color: Colors.white),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() => selectedPondId = val);
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  // Species Field
                  Text('Fish Species', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: speciesController,
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'e.g. Nile Tilapia, African Catfish',
                      hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 14),
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Quantity & Weight
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Quantity (Count)', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: quantityController,
                              keyboardType: TextInputType.number,
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                              decoration: InputDecoration(
                                hintText: '1000',
                                hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 14),
                                filled: true,
                                fillColor: const Color(0xFF1E293B),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Avg Weight (kg)', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: weightController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                              decoration: InputDecoration(
                                hintText: '0.25',
                                hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 14),
                                filled: true,
                                fillColor: const Color(0xFF1E293B),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Save Stock Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final quantity = int.tryParse(quantityController.text) ?? 1000;
                        final weight = double.tryParse(weightController.text) ?? 0.25;

                        final newStock = FishStock(
                          pondId: selectedPondId,
                          species: speciesController.text.trim(),
                          quantity: quantity,
                          averageWeight: weight,
                          source: 'Local Hatchery',
                          costPerUnit: 0.50,
                          dateAdded: DateTime.now(),
                        );

                        try {
                          await _stockRepository.addStock(newStock);

                          if (context.mounted) {
                            Navigator.pop(context);
                            _loadPonds(); // REFRESH THE UI
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(Icons.check_circle_rounded, color: Colors.white),
                                    const SizedBox(width: 10),
                                    Text('Added $quantity ${speciesController.text} fishes to ${targetPond.name}!'),
                                  ],
                                ),
                                backgroundColor: const Color(0xFF10B981),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error adding stock: ${e.toString()}'),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: Text('Save Fish Batch', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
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
          );
        },
      ),
    );
  }

  Future<void> _deletePond(Pond pond) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: Text('Delete ${pond.name}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
        content: Text('Are you sure you want to remove this pond?', style: GoogleFonts.poppins(color: Colors.white70)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.white60)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: GoogleFonts.poppins(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true && pond.id != null) {
      try {
        await _pondRepository.deletePond(pond.id!);
        _loadPonds();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pond deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting pond: ${e.toString()}')),
          );
        }
      }
    }
  }

  Color _getPondTypeColor(PondType type) {
    switch (type) {
      case PondType.earthen:
        return const Color(0xFF8B5CF6);
      case PondType.concrete:
        return const Color(0xFF0284C7);
      case PondType.lined:
        return const Color(0xFF06B6D4);
      case PondType.tank:
        return const Color(0xFF10B981);
    }
  }

  IconData _getPondTypeIcon(PondType type) {
    switch (type) {
      case PondType.earthen:
        return Icons.landscape_rounded;
      case PondType.concrete:
        return Icons.foundation_rounded;
      case PondType.lined:
        return Icons.layers_rounded;
      case PondType.tank:
        return Icons.water_drop_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4)))
          : Padding(
              padding: const EdgeInsets.fromLTRB(18.0, 10.0, 18.0, 40.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Action Banner Card (Dark Glassmorphic)
                  Container(
                    padding: const EdgeInsets.all(18),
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
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pond Management',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                '${_ponds.length} active aquaculture units',
                                style: GoogleFonts.poppins(fontSize: 12, color: Colors.white60),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _navigateToAddPond,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text('New Pond', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0284C7),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Quick Global Add Stock Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => _showAddStockBottomSheet(),
                      icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF06B6D4)),
                      label: Text(
                        'Add Fish Stock to Any Pond',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF06B6D4)),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: const Color(0xFF06B6D4).withValues(alpha: 0.6)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Pond Cards List
                  Expanded(
                    child: ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: _ponds.length,
                      itemBuilder: (context, index) {
                        return _buildGlassPondCard(_ponds[index]);
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildGlassPondCard(Pond pond) {
    final typeColor = _getPondTypeColor(pond.type);
    final typeIcon = _getPondTypeIcon(pond.type);
    final stocks = _pondStocks[pond.id] ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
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
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(typeIcon, color: typeColor, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pond.name,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: typeColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            pond.type.name.toUpperCase(),
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: typeColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.location_on_outlined, size: 14, color: Colors.white60),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            pond.location,
                            style: GoogleFonts.poppins(fontSize: 11, color: Colors.white60),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
                color: const Color(0xFF0F172A),
                onSelected: (val) {
                  if (val == 'edit') _navigateToEditPond(pond);
                  if (val == 'delete') _deletePond(pond);
                },
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'edit', child: Text('Edit Pond', style: GoogleFonts.poppins(color: Colors.white))),
                  PopupMenuItem(value: 'delete', child: Text('Delete', style: GoogleFonts.poppins(color: Colors.redAccent))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withValues(alpha: 0.1)),
          const SizedBox(height: 12),

          // Specs Grid
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSpecItem(Icons.square_foot_rounded, 'Surface Area', '${pond.size} m²'),
              _buildSpecItem(Icons.height_rounded, 'Depth', '${pond.depth} m'),
              _buildSpecItem(Icons.waves_rounded, 'Volume', '${(pond.size * pond.depth).toStringAsFixed(0)} m³'),
            ],
          ),

          // Fish Stock Details Section for Pond A & Pond B
          if (stocks.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.phishing_rounded, size: 16, color: Color(0xFF06B6D4)),
                      const SizedBox(width: 6),
                      Text(
                        'Active Fish Stock',
                        style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...stocks.map((stock) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stock.species,
                                    style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${stock.quantity} pcs • ${stock.averageWeight} kg avg',
                                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.white60),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                '${(stock.quantity * stock.averageWeight).toStringAsFixed(0)} kg',
                                style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF10B981)),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Action Buttons: Add Stock & Manage
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showAddStockBottomSheet(pond),
                  icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF06B6D4), size: 18),
                  label: Text('Add Fish Stock', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF06B6D4))),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    side: const BorderSide(color: Color(0xFF06B6D4)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _navigateToEditPond(pond),
                  icon: const Icon(Icons.settings_suggest_rounded, size: 18),
                  label: Text('Edit Pond', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
        Icon(icon, color: const Color(0xFF06B6D4), size: 20),
        const SizedBox(height: 4),
        Text(label, style: GoogleFonts.poppins(fontSize: 11, color: Colors.white60)),
        Text(value, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
      ],
    );
  }
}
