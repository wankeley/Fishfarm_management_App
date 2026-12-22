import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../database/database_helper.dart';
import '../models/feeding_schedule_model.dart';
import '../services/connectivity_service.dart';
import '../services/offline_sync_service.dart';
import '../services/supabase_service.dart';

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
            .order('schedule_time', ascending: true);

        final schedules = (response as List)
            .map((map) => FeedingSchedule.fromMap(map))
            .toList();
        await _cacheLocal(schedules);
        return schedules;
      } catch (e) {
        debugPrint('Error fetching schedules from Supabase: $e');
      }
    }
    return _getLocalSchedules(pondId);
  }

  Future<FeedingSchedule> addSchedule(FeedingSchedule schedule) async {
    final data = Map<String, dynamic>.from(schedule.toMap());
    if (schedule.id == null) {
      data['id'] = 'sched-${DateTime.now().millisecondsSinceEpoch}';
    }
    final newSchedule = FeedingSchedule.fromMap(data);

    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        final insertData = Map<String, dynamic>.from(newSchedule.toMap());
        if (insertData['id'] != null && insertData['id'].toString().startsWith('sched-')) {
          insertData.remove('id');
        }
        final response = await _supabaseService.client
            .from('feeding_schedules')
            .insert(insertData)
            .select()
            .single();
        final serverSched = FeedingSchedule.fromMap(response);
        await _cacheLocal([serverSched]);
        return serverSched;
      } catch (e) {
        debugPrint('Error adding schedule to Supabase: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('feeding_schedules', 'INSERT', newSchedule.toMap());
    }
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
        debugPrint('Error updating schedule in Supabase: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('feeding_schedules', 'UPDATE', schedule.toMap());
    }
    await _cacheLocal([schedule]);
  }

  Future<void> deleteSchedule(String scheduleId) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        await _supabaseService.client
            .from('feeding_schedules')
            .delete()
            .eq('id', scheduleId);
        final db = await _dbHelper.database;
        await db.delete('feeding_schedules', where: 'id = ?', whereArgs: [scheduleId]);
        return;
      } catch (e) {
        debugPrint('Error deleting schedule from Supabase: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('feeding_schedules', 'DELETE', {'id': scheduleId});
    }

    final db = await _dbHelper.database;
    await db.delete('feeding_schedules', where: 'id = ?', whereArgs: [scheduleId]);
  }

  Future<void> _cacheLocal(List<FeedingSchedule> schedules) async {
    final db = await _dbHelper.database;
    for (final s in schedules) {
      final data = DatabaseHelper.toSqliteRow(s.toMap());
      data['id'] = data['id'].toString();
      await db.insert(
        'feeding_schedules',
        data,
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<FeedingSchedule>> _getLocalSchedules(String pondId) async {
    final db = await _dbHelper.database;
    final results = await db.query(
      'feeding_schedules',
      where: 'pond_id = ?',
      whereArgs: [pondId],
      orderBy: 'schedule_time ASC',
    );
    return results.map((map) => FeedingSchedule.fromMap(map)).toList();
  }
}
