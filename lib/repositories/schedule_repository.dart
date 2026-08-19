import '../models/feeding_schedule_model.dart';
import '../services/supabase_service.dart';
import '../services/offline_sync_service.dart';
import '../services/connectivity_service.dart';
import '../database/database_helper.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

class ScheduleRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final OfflineSyncService _offlineSync = OfflineSyncService.instance;
  final ConnectivityService _connectivity = ConnectivityService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<FeedingSchedule>> getByPondId(String pondId) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        final response = await _supabaseService.client
            .from('feeding_schedules')
            .select()
            .eq('pond_id', pondId)
            .eq('active', true);

        final schedules = (response as List).map((map) => FeedingSchedule.fromMap(map)).toList();
        await _cacheLocal(schedules);
        return schedules;
      } catch (e) {
        // Fall back to local
      }
    }
    return _getLocalSchedules(pondId);
  }

  Future<FeedingSchedule> addSchedule(FeedingSchedule schedule) async {
    final Map<String, dynamic> data = schedule.toMap();
    if (schedule.id == null) {
      data['id'] = 'sched-local-${DateTime.now().millisecondsSinceEpoch}';
    }
    final newSchedule = FeedingSchedule.fromMap(data);

    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        final response = await _supabaseService.client
            .from('feeding_schedules')
            .insert(newSchedule.toMap())
            .select()
            .single();
        final serverSched = FeedingSchedule.fromMap(response);
        await _cacheLocal([serverSched]);
        return serverSched;
      } catch (e) {
        // Fallback to queue
      }
    }
    
    await _offlineSync.queueOperation('feeding_schedules', 'INSERT', newSchedule.toMap());
    await _cacheLocal([newSchedule]);
    return newSchedule;
  }

  Future<void> updateSchedule(FeedingSchedule schedule) async {
    if (schedule.id == null) return;
    
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        await _supabaseService.client
            .from('feeding_schedules')
            .update(schedule.toMap())
            .eq('id', schedule.id!);
        await _cacheLocal([schedule]);
        return;
      } catch (e) {
        // Fall back to queue
      }
    }
    
    await _offlineSync.queueOperation('feeding_schedules', 'UPDATE', schedule.toMap());
    await _cacheLocal([schedule]);
  }

  Future<void> deleteSchedule(String scheduleId) async {
    final data = {'id': scheduleId, 'active': false};
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        await _supabaseService.client
            .from('feeding_schedules')
            .update(data)
            .eq('id', scheduleId);
            
        final db = await _dbHelper.database;
        await db.update('feeding_schedules', data, where: 'id = ?', whereArgs: [scheduleId]);
        return;
      } catch (e) {
        // Fallback to queue
      }
    }
    
    await _offlineSync.queueOperation('feeding_schedules', 'DELETE', data);
    
    // Soft delete locally
    final db = await _dbHelper.database;
    await db.update('feeding_schedules', data, where: 'id = ?', whereArgs: [scheduleId]);
  }

  // --- Local Cache Helpers ---

  Future<void> _cacheLocal(List<FeedingSchedule> schedules) async {
    final db = await _dbHelper.database;
    for (var s in schedules) {
      final data = s.toMap();
      data['id'] = data['id'].toString();
      await db.insert('feeding_schedules', data, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    }
  }

  Future<List<FeedingSchedule>> _getLocalSchedules(String pondId) async {
    final db = await _dbHelper.database;
    final results = await db.query('feeding_schedules', where: 'active = ? AND pond_id = ?', whereArgs: [1, pondId]);
    return results.map((map) => FeedingSchedule.fromMap(map)).toList();
  }
}
