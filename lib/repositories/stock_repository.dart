
import '../models/fish_stock_model.dart';
import '../services/supabase_service.dart';

class StockRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;

  static final List<FishStock> _localStocks = [
    FishStock(
      id: 'stock-001',
      species: 'Catfish (Clarias)',
      quantity: 1500,
      averageWeight: 0.25,
      source: 'Aquaculture Hatchery Co.',
      costPerUnit: 0.15,
      pondId: 'pond-001',
    ),
    FishStock(
      id: 'stock-002',
      species: 'Tilapia (Oreochromis niloticus)',
      quantity: 3000,
      averageWeight: 0.40,
      source: 'National Seed Center',
      costPerUnit: 0.20,
      pondId: 'pond-002',
    ),
  ];

  Future<List<FishStock>> getByPondId(String pondId) async {
    if (_supabaseService.isInitialized) {
      final response = await _supabaseService.client
          .from('fish_stocks')
          .select()
          .eq('pond_id', pondId)
          .eq('active', true)
          .order('date_added', ascending: false);

      return (response as List).map((map) => FishStock.fromMap(map)).toList();
    }
    return _localStocks.where((s) => s.pondId == pondId).toList();
  }

  Future<FishStock> addStock(FishStock stock) async {
    if (_supabaseService.isInitialized) {
      final response = await _supabaseService.client
          .from('fish_stocks')
          .insert(stock.toMap())
          .select()
          .single();
      return FishStock.fromMap(response);
    }
    final newStock = stock.copyWith(id: 'stock-${DateTime.now().millisecondsSinceEpoch}');
    _localStocks.insert(0, newStock);
    return newStock;
  }
}
