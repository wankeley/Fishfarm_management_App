import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../database/database_helper.dart';
import '../models/water_quality_model.dart';
import '../services/connectivity_service.dart';
import '../services/offline_sync_service.dart';
import '../services/supabase_service.dart';

class WaterQualityRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final OfflineSyncService _offlineSync = OfflineSyncService.instance;
  final ConnectivityService _connectivity = ConnectivityService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<WaterQualityReading>> getByPondId(String pondId, {int limit = 30}) async {
    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        final response = await _supabaseService.client
            .from('water_quality_readings')
            .select()
            .eq('pond_id', pondId)
            .order('recorded_at', ascending: false)
            .limit(limit);

        final readings = (response as List)
            .map((map) => WaterQualityReading.fromMap(map))
            .toList();
        await _cacheLocal(readings);
        return readings;
      } catch (e) {
        debugPrint('Error fetching water quality readings from Supabase: $e');
      }
    }

    return _getLocalReadings(pondId, limit: limit);
  }

  Future<WaterQualityReading?> getLatestByPondId(String pondId) async {
    final readings = await getByPondId(pondId, limit: 1);
    return readings.isNotEmpty ? readings.first : null;
  }

  Future<WaterQualityReading> addReading(WaterQualityReading reading) async {
    final newReading = reading.id == null
        ? reading.copyWith(id: 'wq-${DateTime.now().millisecondsSinceEpoch}')
        : reading;

    if (_supabaseService.isInitialized && _connectivity.isOnline) {
      try {
        final insertData = Map<String, dynamic>.from(newReading.toMap());
        if (insertData['id'] != null && insertData['id'].toString().startsWith('wq-')) {
          insertData.remove('id');
        }
        final response = await _supabaseService.client
            .from('water_quality_readings')
            .insert(insertData)
            .select()
            .single();
        final serverReading = WaterQualityReading.fromMap(response);
        await _cacheLocal([serverReading]);
        return serverReading;
      } catch (e) {
        debugPrint('Error adding water quality reading to Supabase: $e');
      }
    }

    if (_supabaseService.isInitialized) {
      await _offlineSync.queueOperation('water_quality_readings', 'INSERT', newReading.toMap());
    }
    await _cacheLocal([newReading]);
    return newReading;
  }

  Future<void> _cacheLocal(List<WaterQualityReading> readings) async {
    final db = await _dbHelper.database;
    for (final reading in readings) {
      final data = DatabaseHelper.toSqliteRow(reading.toMap());
      data['id'] = data['id'].toString();
      await db.insert(
        'water_quality_readings',
        data,
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<WaterQualityReading>> _getLocalReadings(String pondId, {int limit = 30}) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'water_quality_readings',
      where: 'pond_id = ?',
      whereArgs: [pondId],
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
    return rows.map((map) => WaterQualityReading.fromMap(map)).toList();
  }
}
