import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import 'supabase_service.dart';
import 'connectivity_service.dart';

class OfflineSyncService {
  static final OfflineSyncService instance = OfflineSyncService._internal();
  OfflineSyncService._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SupabaseService _supabaseService = SupabaseService.instance;
  final ConnectivityService _connectivityService = ConnectivityService.instance;

  bool _isSyncing = false;

  void initialize() {
    _connectivityService.onlineStatusStream.listen((isOnline) {
      if (isOnline) {
        syncPendingOperations();
      }
    });
  }

  /// Queues an operation for later sync if offline
  Future<void> queueOperation(String table, String operation, Map<String, dynamic> data) async {
    final db = await _dbHelper.database;
    await db.insert('sync_queue', {
      'table_name': table,
      'operation': operation,
      'data': jsonEncode(data),
      'created_at': DateTime.now().toIso8601String(),
    });
    
    // Attempt immediate sync if online
    if (_connectivityService.isOnline) {
      syncPendingOperations();
    }
  }

  /// Replays queued operations against Supabase
  Future<void> syncPendingOperations() async {
    if (_isSyncing || !_supabaseService.isInitialized || !_connectivityService.isOnline) return;
    
    _isSyncing = true;
    try {
      final db = await _dbHelper.database;
      final pendingOps = await db.query('sync_queue', orderBy: 'id ASC');

      if (pendingOps.isEmpty) {
        _isSyncing = false;
        return;
      }

      debugPrint('Syncing ${pendingOps.length} pending operations...');

      for (var op in pendingOps) {
        final id = op['id'] as int;
        final table = op['table_name'] as String;
        final operation = op['operation'] as String;
        final data = jsonDecode(op['data'] as String) as Map<String, dynamic>;

        bool success = false;

        try {
          if (operation == 'INSERT') {
            await _supabaseService.client.from(table).insert(data);
            success = true;
          } else if (operation == 'UPDATE') {
            if (data.containsKey('id')) {
              await _supabaseService.client.from(table).update(data).eq('id', data['id']);
              success = true;
            }
          } else if (operation == 'DELETE') {
             if (data.containsKey('id')) {
                // We use soft deletes (update active = false) or hard deletes based on schema
                // Let's assume soft delete if data contains 'active' : false, or fallback to real delete
                if (data.containsKey('active') && data['active'] == false) {
                    await _supabaseService.client.from(table).update({'active': false}).eq('id', data['id']);
                } else {
                    await _supabaseService.client.from(table).delete().eq('id', data['id']);
                }
                success = true;
             }
          }
        } catch (e) {
          debugPrint('Error syncing operation $id ($operation on $table): $e');
          // If it's a conflict or fatal error, we might want to discard it, but for now we keep it to retry
        }

        if (success) {
          await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
        }
      }
    } catch (e) {
      debugPrint('Error during sync block: $e');
    } finally {
      _isSyncing = false;
    }
  }
}
