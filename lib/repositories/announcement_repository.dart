import '../database/database_helper.dart';
import '../models/announcement_model.dart';
import '../services/supabase_service.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

class AnnouncementRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<Announcement>> getAnnouncements() async {
    // 1. Try to fetch from Supabase
    if (_supabaseService.isInitialized) {
      try {
        final response = await _supabaseService.client
            .from('announcements')
            .select()
            .eq('active', true)
            .order('created_at', ascending: false);
            
        final announcements = (response as List).map((map) => Announcement.fromMap(map)).toList();
        
        // Cache to SQLite
        await _cacheAnnouncementsLocally(announcements);
        
        return announcements;
      } catch (e) {
        // Fall back to local on error
      }
    }

    // 2. Fall back to local SQLite
    return _getLocalAnnouncements();
  }

  Future<Announcement> addAnnouncement(Announcement announcement) async {
    if (_supabaseService.isInitialized) {
      try {
        final response = await _supabaseService.client
            .from('announcements')
            .insert(announcement.toMap())
            .select()
            .single();
            
        final newAnnouncement = Announcement.fromMap(response);
        
        // Cache to local
        await _cacheAnnouncementsLocally([newAnnouncement]);
        
        return newAnnouncement;
      } catch (e) {
        // Handle error or throw
        throw Exception('Failed to add announcement: $e');
      }
    } else {
       // Local only for demo
       final newAnnouncement = announcement.copyWith(
         id: 'ann-${DateTime.now().millisecondsSinceEpoch}'
       );
       await _cacheAnnouncementsLocally([newAnnouncement]);
       return newAnnouncement;
    }
  }

  Future<void> _cacheAnnouncementsLocally(List<Announcement> announcements) async {
    final db = await _dbHelper.database;
    for (var a in announcements) {
      await db.insert(
        'announcements', 
        a.toMap(),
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
