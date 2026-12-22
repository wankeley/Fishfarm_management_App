import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../database/database_helper.dart';
import '../models/announcement_model.dart';
import '../services/supabase_service.dart';

class AnnouncementRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<Announcement>> getAnnouncements() async {
    if (_supabaseService.isInitialized) {
      try {
        final response = await _supabaseService.client
            .from('announcements')
            .select()
            .eq('active', true)
            .order('created_at', ascending: false);

        final announcements = (response as List)
            .map((map) => Announcement.fromMap(map))
            .toList();

        await _cacheAnnouncementsLocally(announcements);
        return announcements;
      } catch (e) {
        debugPrint('Supabase announcements fallback to SQLite: $e');
      }
    }

    return _getLocalAnnouncements();
  }

  Future<Announcement> addAnnouncement(Announcement announcement) async {
    if (_supabaseService.isInitialized) {
      try {
        final insertData = Map<String, dynamic>.from(announcement.toMap())..remove('id');
        final response = await _supabaseService.client
            .from('announcements')
            .insert(insertData)
            .select()
            .single();

        final newAnnouncement = Announcement.fromMap(response);
        await _cacheAnnouncementsLocally([newAnnouncement]);
        return newAnnouncement;
      } catch (e) {
        throw Exception('Failed to add announcement: $e');
      }
    } else {
      final newAnnouncement = announcement.copyWith(
        id: announcement.id ?? 'ann-${DateTime.now().millisecondsSinceEpoch}',
      );
      await _cacheAnnouncementsLocally([newAnnouncement]);
      return newAnnouncement;
    }
  }

  Future<void> _cacheAnnouncementsLocally(List<Announcement> announcements) async {
    final db = await _dbHelper.database;
    for (final a in announcements) {
      final data = DatabaseHelper.toSqliteRow(a.toMap());
      data['id'] = data['id'].toString();
      await db.insert(
        'announcements',
        data,
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<Announcement>> _getLocalAnnouncements() async {
    final db = await _dbHelper.database;
    final results = await db.query(
      'announcements',
      where: 'active = ?',
      whereArgs: [1],
      orderBy: 'created_at DESC',
    );
    return results.map((map) => Announcement.fromMap(map)).toList();
  }
}
