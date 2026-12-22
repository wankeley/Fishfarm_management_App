import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../database/database_helper.dart';
import '../models/pond_model.dart';
import '../services/connectivity_service.dart';
import '../services/offline_sync_service.dart';
import '../services/supabase_service.dart';

class PondRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final OfflineSyncService _offlineSync = OfflineSyncService.instance;
  final ConnectivityService _connectivity = ConnectivityService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<Pond>> getByFarmerId(String farmerId) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        var query = _supabaseService.client
            .from('ponds')
            .select()
            .eq('active', true);

        if (farmerId.isNotEmpty) {
          query = query.eq('farmer_id', farmerId);
        }

        final response = await query.order('created_at', ascending: false);
        final ponds = (response as List).map((map) => Pond.fromMap(map)).toList();

        if (ponds.isNotEmpty) {
          await _cacheLocal(ponds);
          return ponds;
        }

        final localPonds = await _getLocalPonds(farmerId);
        if (localPonds.isNotEmpty) {
          return localPonds;
        }
        return ponds;
      } catch (e) {
        debugPrint('Error fetching ponds from Supabase: $e');
        return _getLocalPonds(farmerId);
      }
    }

    return _getLocalPonds(farmerId);
  }

  Future<Pond> addPond(Pond pond) async {
    final data = Map<String, dynamic>.from(pond.toMap());
    if (pond.id == null) {
      data['id'] = 'pond-${DateTime.now().millisecondsSinceEpoch}';
    }

    final newPond = Pond.fromMap(data);

    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        final insertData = Map<String, dynamic>.from(newPond.toMap());
        if (insertData['id'] != null && insertData['id'].toString().startsWith('pond-')) {
          insertData.remove('id');
        }

        final response = await _supabaseService.client
            .from('ponds')
            .insert(insertData)
            .select()
            .single();
        final serverPond = Pond.fromMap(response);
        await _cacheLocal([serverPond]);
        return serverPond;
      } catch (e) {
        debugPrint('Error adding pond to Supabase: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('ponds', 'INSERT', newPond.toMap());
    }
    await _cacheLocal([newPond]);
    return newPond;
  }

  Future<void> updatePond(Pond pond) async {
    if (pond.id == null) return;

    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        await _supabaseService.client
            .from('ponds')
            .update(pond.toMap())
            .eq('id', pond.id!);
        await _cacheLocal([pond]);
        return;
      } catch (e) {
        debugPrint('Error updating pond in Supabase: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('ponds', 'UPDATE', pond.toMap());
    }
    await _cacheLocal([pond]);
  }

  Future<void> deletePond(String pondId) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        await _supabaseService.client
            .from('ponds')
            .update({'id': pondId, 'active': false})
            .eq('id', pondId);

        final db = await _dbHelper.database;
        await db.update('ponds', {'active': 0}, where: 'id = ?', whereArgs: [pondId]);
        return;
      } catch (e) {
        debugPrint('Error deleting pond from Supabase: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('ponds', 'DELETE', {'id': pondId, 'active': false});
    }

    final db = await _dbHelper.database;
    await db.update('ponds', {'active': 0}, where: 'id = ?', whereArgs: [pondId]);
  }

  Future<void> _cacheLocal(List<Pond> ponds) async {
    final db = await _dbHelper.database;
    for (final p in ponds) {
      final data = DatabaseHelper.toSqliteRow(p.toMap());
      data['id'] = data['id'].toString();
      await db.insert('ponds', data, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    }
  }

  Future<List<Pond>> _getLocalPonds(String farmerId) async {
    final db = await _dbHelper.database;
    final results = farmerId.isEmpty
        ? await db.query(
            'ponds',
            where: 'active = ?',
            whereArgs: [1],
            orderBy: 'created_at DESC',
          )
        : await db.query(
            'ponds',
            where: 'active = ? AND farmer_id = ?',
            whereArgs: [1, farmerId],
            orderBy: 'created_at DESC',
          );
    return results.map((map) => Pond.fromMap(map)).toList();
  }
}
