import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../database/database_helper.dart';
import '../models/chat_message_model.dart';
import '../services/supabase_service.dart';

class ChatRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<ChatMessage>> getMessages(String currentUserId, {bool isVet = false}) async {
    if (_supabaseService.isInitialized) {
      try {
        if (isVet) {
          final response = await _supabaseService.client
              .from('chat_messages')
              .select()
              .order('timestamp', ascending: true);
          final msgs = (response as List).map((map) => ChatMessage.fromMap(map)).toList();
          await _cacheLocal(msgs);
          return msgs;
        } else {
          final response = await _supabaseService.client
              .from('chat_messages')
              .select()
              .or('sender_id.eq.$currentUserId,receiver_id.eq.$currentUserId,receiver_id.is.null')
              .order('timestamp', ascending: true);
          final msgs = (response as List).map((map) => ChatMessage.fromMap(map)).toList();
          await _cacheLocal(msgs);
          return msgs;
        }
      } catch (e) {
        debugPrint('Supabase getMessages fallback to SQLite: $e');
      }
    }

    return _getLocalMessages(currentUserId, isVet: isVet);
  }

  Stream<List<ChatMessage>> getMessagesStream(String currentUserId, {bool isVet = false}) {
    if (_supabaseService.isInitialized) {
      return _supabaseService.client
          .from('chat_messages')
          .stream(primaryKey: ['id'])
          .order('timestamp', ascending: true)
          .map((list) => list.map((map) => ChatMessage.fromMap(map)).toList());
    }
    return Stream.fromFuture(_getLocalMessages(currentUserId, isVet: isVet));
  }

  Future<ChatMessage> sendTextMessage(
    String senderId,
    String text, {
    String? receiverId,
  }) async {
    final msg = ChatMessage(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      senderId: senderId,
      receiverId: receiverId ??
          (senderId == DatabaseHelper.demoVetId ? null : DatabaseHelper.demoVetId),
      content: text,
      messageType: MessageType.text,
      timestamp: DateTime.now(),
    );

    if (_supabaseService.isInitialized) {
      final insertData = Map<String, dynamic>.from(msg.toMap())..remove('id');
      final response = await _supabaseService.client
          .from('chat_messages')
          .insert(insertData)
          .select()
          .single();
      final saved = ChatMessage.fromMap(response);
      await _cacheLocal([saved]);
      return saved;
    }

    // Local SQLite Demo Mode
    await _cacheLocal([msg]);

    // Auto-reply from demo vet when a farmer sends a message
    if (senderId != DatabaseHelper.demoVetId) {
      final reply = ChatMessage(
        id: 'msg-vet-${DateTime.now().millisecondsSinceEpoch + 1}',
        senderId: DatabaseHelper.demoVetId,
        receiverId: senderId,
        content: _buildDemoVetReply(text, hasImage: false),
        messageType: MessageType.text,
        timestamp: DateTime.now().add(const Duration(seconds: 1)),
      );
      await _cacheLocal([reply]);
    }

    return msg;
  }

  Future<ChatMessage?> sendImageMessage(
    String senderId,
    File imageFile, {
    String? receiverId,
    String? caption,
  }) async {
    final imageUrl = await _supabaseService.uploadChatImage(imageFile, senderId);
    if (imageUrl == null) {
      debugPrint('Failed to upload image');
      return null;
    }

    final msg = ChatMessage(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      senderId: senderId,
      receiverId: receiverId ??
          (senderId == DatabaseHelper.demoVetId ? null : DatabaseHelper.demoVetId),
      content: (caption != null && caption.trim().isNotEmpty)
          ? caption.trim()
          : 'Shared an image',
      imageUrl: imageUrl,
      messageType: MessageType.image,
      timestamp: DateTime.now(),
    );

    if (_supabaseService.isInitialized) {
      final insertData = Map<String, dynamic>.from(msg.toMap())..remove('id');
      final response = await _supabaseService.client
          .from('chat_messages')
          .insert(insertData)
          .select()
          .single();
      final saved = ChatMessage.fromMap(response);
      await _cacheLocal([saved]);
      return saved;
    }

    // Local SQLite Demo Mode
    await _cacheLocal([msg]);

    if (senderId != DatabaseHelper.demoVetId) {
      final reply = ChatMessage(
        id: 'msg-vet-${DateTime.now().millisecondsSinceEpoch + 1}',
        senderId: DatabaseHelper.demoVetId,
        receiverId: senderId,
        content: _buildDemoVetReply(caption ?? '', hasImage: true),
        messageType: MessageType.text,
        timestamp: DateTime.now().add(const Duration(seconds: 1)),
      );
      await _cacheLocal([reply]);
    }

    return msg;
  }

  String _buildDemoVetReply(String text, {required bool hasImage}) {
    final lower = text.toLowerCase();

    if (hasImage) {
      return 'Thank you for sharing the photo. In this demo preview, please look closely for fin fraying, white cysts, or red ulcers. Keep affected fish isolated and log a fresh pH, ammonia, and dissolved oxygen reading.';
    }
    if (lower.contains('ph')) {
      return 'Ideal pond pH is 6.8–8.0. If pH drops below 6.5, apply agricultural lime gradually (do not raise pH by more than 0.5 per day) and re-test both morning and afternoon.';
    }
    if (lower.contains('ammonia')) {
      return 'Safe unionized ammonia should stay below 0.05 mg/L. Immediately reduce feeding by 30–50%, perform a 25% partial water exchange, and verify bio-filter flow.';
    }
    if (lower.contains('oxygen') || lower.contains('do') || lower.contains('gasp')) {
      return 'Fish gasping at the surface signals low dissolved oxygen (< 4 mg/L). Switch on paddlewheel or air-stone aerators immediately and pause feeding until DO recovers above 5.5 mg/L.';
    }
    if (lower.contains('feed') || lower.contains('ratio') || lower.contains('pellet')) {
      return 'Target 3–5% of total biomass daily for fingerlings and 2–3% for grow-out fish, split into morning and late afternoon meals. Observe intake within 15 minutes to avoid waste.';
    }
    if (lower.contains('white spot') || lower.contains('ich') || lower.contains('disease') || lower.contains('symptom') || lower.contains('referral')) {
      return 'I have logged your health concern. Quarantine visibly affected fish right away, increase aeration, and try the Disease Diagnostics tool to compare symptoms while monitoring water temperature and pH.';
    }

    return 'Thanks for reaching out! Keep monitoring daily pH (6.8–8.0), temperature (25–30°C), and dissolved oxygen (> 5 mg/L). Feel free to attach a pond or fish photo for closer review.';
  }

  Future<void> _cacheLocal(List<ChatMessage> messages) async {
    final db = await _dbHelper.database;
    for (final msg in messages) {
      final data = DatabaseHelper.toSqliteRow(msg.toMap());
      data['id'] = (data['id'] ?? 'msg-${DateTime.now().microsecondsSinceEpoch}').toString();
      await db.insert(
        'chat_messages',
        data,
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<ChatMessage>> _getLocalMessages(String currentUserId, {bool isVet = false}) async {
    final db = await _dbHelper.database;
    final rows = isVet
        ? await db.query('chat_messages', orderBy: 'timestamp ASC')
        : await db.query(
            'chat_messages',
            where: 'sender_id = ? OR receiver_id = ? OR receiver_id IS NULL',
            whereArgs: [currentUserId, currentUserId],
            orderBy: 'timestamp ASC',
          );
    return rows.map((map) => ChatMessage.fromMap(map)).toList();
  }
}
