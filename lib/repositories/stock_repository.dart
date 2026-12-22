import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../database/database_helper.dart';
import '../models/fish_stock_model.dart';
import '../services/connectivity_service.dart';
import '../services/offline_sync_service.dart';
import '../services/supabase_service.dart';

class StockRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final OfflineSyncService _offlineSync = OfflineSyncService.instance;
  final ConnectivityService _connectivity = ConnectivityService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<FishStock>> getByPondId(String pondId) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        final response = await _supabaseService.client
            .from('fish_stocks')
            .select()
            .eq('pond_id', pondId)
            .eq('active', true)
            .order('date_added', ascending: false);

        final stocks = (response as List).map((map) => FishStock.fromMap(map)).toList();
        await _cacheLocal(stocks);
        return stocks;
      } catch (e) {
        debugPrint('Error fetching fish stocks from Supabase: $e');
      }
    }

    return _getLocalStocks(pondId);
  }

  Future<FishStock> addStock(FishStock stock) async {
    final newStock = stock.id == null
        ? stock.copyWith(id: 'stock-${DateTime.now().millisecondsSinceEpoch}')
        : stock;

    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        final insertData = Map<String, dynamic>.from(newStock.toMap());
        if (insertData['id'] != null && insertData['id'].toString().startsWith('stock-')) {
          insertData.remove('id');
        }
        final response = await _supabaseService.client
            .from('fish_stocks')
            .insert(insertData)
            .select()
            .single();
        final serverStock = FishStock.fromMap(response);
        await _cacheLocal([serverStock]);
        return serverStock;
      } catch (e) {
        debugPrint('Error adding fish stock to Supabase: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('fish_stocks', 'INSERT', newStock.toMap());
    }
    await _cacheLocal([newStock]);
    return newStock;
  }

  Future<void> deleteStock(String stockId) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        await _supabaseService.client
            .from('fish_stocks')
            .update({'id': stockId, 'active': false})
            .eq('id', stockId);
        final db = await _dbHelper.database;
        await db.update('fish_stocks', {'active': 0}, where: 'id = ?', whereArgs: [stockId]);
        return;
      } catch (e) {
        debugPrint('Error deleting fish stock from Supabase: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('fish_stocks', 'DELETE', {'id': stockId, 'active': false});
    }
    final db = await _dbHelper.database;
    await db.update('fish_stocks', {'active': 0}, where: 'id = ?', whereArgs: [stockId]);
  }

  Future<void> _cacheLocal(List<FishStock> stocks) async {
    final db = await _dbHelper.database;
    for (final stock in stocks) {
      final data = DatabaseHelper.toSqliteRow(stock.toMap());
      data['id'] = data['id'].toString();
      await db.insert('fish_stocks', data, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    }
  }

  Future<List<FishStock>> _getLocalStocks(String pondId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'fish_stocks',
      where: 'active = ? AND pond_id = ?',
      whereArgs: [1, pondId],
      orderBy: 'date_added DESC',
    );
    return rows.map((map) => FishStock.fromMap(map)).toList();
  }
}
