import 'package:flutter/foundation.dart';
import '../models/pond_model.dart';
import '../services/supabase_service.dart';
import '../services/offline_sync_service.dart';
import '../services/connectivity_service.dart';
import '../database/database_helper.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

class PondRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final OfflineSyncService _offlineSync = OfflineSyncService.instance;
  final ConnectivityService _connectivity = ConnectivityService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<Pond>> getByFarmerId(String farmerId) async {
    // Attempt online fetch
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
        final List<dynamic> data = response as List;
        final ponds = data.map((map) => Pond.fromMap(map)).toList();
        
        if (ponds.isNotEmpty) {
          // Only update cache when Supabase returns real data
          await _cacheLocal(ponds);
          return ponds;
        }

        // Supabase returned empty — could be RLS filtering, auth session issue, 
        // or the user genuinely has no ponds yet.
        debugPrint('Supabase returned 0 ponds for farmer $farmerId.');
        
        // Smart fallback: Check local cache first before returning empty
        final localPonds = await _getLocalPonds(farmerId);
        if (localPonds.isNotEmpty) {
          debugPrint('Online query was empty, but local cache has ${localPonds.length} ponds. Returning cache.');
          return localPonds;
        }

        return ponds; // Genuinely empty everywhere
      } catch (e) {
        debugPrint('CRITICAL: Error fetching ponds from Supabase: $e');
        // Fall back to local cache immediately on network error
        return _getLocalPonds(farmerId);
      }
    }
    
    // Fetch from local cache
    return _getLocalPonds(farmerId);
  }

  Future<Pond> addPond(Pond pond) async {
    final Map<String, dynamic> data = pond.toMap();
    // Generate UUID if we are doing local insert first
    if (pond.id == null) {
      data['id'] = 'local-${DateTime.now().millisecondsSinceEpoch}';
    }
    
    final newPond = Pond.fromMap(data);

    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        // Let Supabase generate the UUID by removing the local id
        final insertData = Map<String, dynamic>.from(newPond.toMap());
        if (insertData['id'] != null && insertData['id'].toString().startsWith('local-')) {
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
        // Fallback to queue for offline sync
      }
    }

    // Queue for sync and cache locally
    await _offlineSync.queueOperation('ponds', 'INSERT', newPond.toMap());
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
        // Fallback to queue
      }
    }
    
    await _offlineSync.queueOperation('ponds', 'UPDATE', pond.toMap());
    await _cacheLocal([pond]);
  }

  Future<void> deletePond(String pondId) async {
    final data = {'id': pondId, 'active': false};
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        await _supabaseService.client
            .from('ponds')
            .update(data)
            .eq('id', pondId);
        
        // Remove locally
        final db = await _dbHelper.database;
        await db.update('ponds', data, where: 'id = ?', whereArgs: [pondId]);
        return;
      } catch (e) {
        debugPrint('Error deleting pond from Supabase: $e');
        // Fallback to queue
      }
    }
    
    await _offlineSync.queueOperation('ponds', 'DELETE', data);
    
    // Soft delete locally
    final db = await _dbHelper.database;
    await db.update('ponds', data, where: 'id = ?', whereArgs: [pondId]);
  }

  // --- Local Cache Helpers ---
  
  Future<void> _cacheLocal(List<Pond> ponds) async {
    final db = await _dbHelper.database;
    for (var p in ponds) {
      final data = p.toMap();
      // Ensure id is a string for local insertion if type mismatch
      data['id'] = data['id'].toString();
      await db.insert('ponds', data, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    }
  }

  Future<List<Pond>> _getLocalPonds(String farmerId) async {
    final db = await _dbHelper.database;
    final results = farmerId.isEmpty
        ? await db.query('ponds', where: 'active = ?', whereArgs: [1], orderBy: 'created_at DESC')
        : await db.query('ponds', where: 'active = ? AND farmer_id = ?', whereArgs: [1, farmerId], orderBy: 'created_at DESC');
    return results.map((map) => Pond.fromMap(map)).toList();
  }
}
