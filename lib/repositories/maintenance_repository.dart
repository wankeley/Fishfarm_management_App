import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../database/database_helper.dart';
import '../models/maintenance_log_model.dart';
import '../services/connectivity_service.dart';
import '../services/offline_sync_service.dart';
import '../services/supabase_service.dart';

class MaintenanceRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final OfflineSyncService _offlineSync = OfflineSyncService.instance;
  final ConnectivityService _connectivity = ConnectivityService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<MaintenanceLog>> getByFarmerId(String farmerId) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        var query = _supabaseService.client.from('maintenance_logs').select();
        final response = farmerId.isEmpty
            ? await query.order('log_date', ascending: false)
            : await query.eq('farmer_id', farmerId).order('log_date', ascending: false);

        final logs = (response as List).map((map) => MaintenanceLog.fromMap(map)).toList();
        await _cacheLocal(logs);
        return logs;
      } catch (e) {
        debugPrint('Supabase maintenance error: $e');
      }
    }

    return _getLocalLogs(farmerId);
  }

  Future<MaintenanceLog> addLog(MaintenanceLog log) async {
    final newLog = log.id == null
        ? log.copyWith(id: 'maint-${DateTime.now().millisecondsSinceEpoch}')
        : log;

    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        final insertData = Map<String, dynamic>.from(newLog.toMap());
        if (insertData['id'] != null && insertData['id'].toString().startsWith('maint-')) {
          insertData.remove('id');
        }
        final response = await _supabaseService.client
            .from('maintenance_logs')
            .insert(insertData)
            .select()
            .single();
        final serverLog = MaintenanceLog.fromMap(response);
        await _cacheLocal([serverLog]);
        return serverLog;
      } catch (e) {
        debugPrint('Supabase addLog error: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('maintenance_logs', 'INSERT', newLog.toMap());
    }
    await _cacheLocal([newLog]);
    return newLog;
  }

  Future<void> updateStatus(String logId, String newStatus) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        await _supabaseService.client
            .from('maintenance_logs')
            .update({'status': newStatus})
            .eq('id', logId);
        final db = await _dbHelper.database;
        await db.update(
          'maintenance_logs',
          {'status': newStatus},
          where: 'id = ?',
          whereArgs: [logId],
        );
        return;
      } catch (e) {
        debugPrint('Supabase updateStatus error: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation(
        'maintenance_logs',
        'UPDATE',
        {'id': logId, 'status': newStatus},
      );
    }

    final db = await _dbHelper.database;
    await db.update(
      'maintenance_logs',
      {'status': newStatus},
      where: 'id = ?',
      whereArgs: [logId],
    );
  }

  Future<void> deleteLog(String logId) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        await _supabaseService.client.from('maintenance_logs').delete().eq('id', logId);
      } catch (e) {
        debugPrint('Supabase deleteLog error: $e');
      }
    }

    final db = await _dbHelper.database;
    await db.delete('maintenance_logs', where: 'id = ?', whereArgs: [logId]);
  }

  Future<void> _cacheLocal(List<MaintenanceLog> logs) async {
    final db = await _dbHelper.database;
    for (final log in logs) {
      final data = DatabaseHelper.toSqliteRow(log.toMap());
      data['id'] = data['id'].toString();
      await db.insert(
        'maintenance_logs',
        data,
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<MaintenanceLog>> _getLocalLogs(String farmerId) async {
    final db = await _dbHelper.database;
    final rows = farmerId.isEmpty
        ? await db.query('maintenance_logs', orderBy: 'log_date DESC')
        : await db.query(
            'maintenance_logs',
            where: 'farmer_id = ?',
            whereArgs: [farmerId],
            orderBy: 'log_date DESC',
          );
    return rows.map((map) => MaintenanceLog.fromMap(map)).toList();
  }
}
