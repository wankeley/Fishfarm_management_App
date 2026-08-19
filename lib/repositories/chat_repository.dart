import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/chat_message_model.dart';
import '../services/supabase_service.dart';

class ChatRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;



  Future<List<ChatMessage>> getMessages(String currentUserId, {bool isVet = false}) async {
    if (_supabaseService.isInitialized) {
      if (isVet) {
        final response = await _supabaseService.client
            .from('chat_messages')
            .select()
            .order('timestamp', ascending: true);
        return (response as List).map((map) => ChatMessage.fromMap(map)).toList();
      } else {
        final response = await _supabaseService.client
            .from('chat_messages')
            .select()
            .or('sender_id.eq.$currentUserId,receiver_id.eq.$currentUserId,receiver_id.is.null')
            .order('timestamp', ascending: true);
        return (response as List).map((map) => ChatMessage.fromMap(map)).toList();
      }
    }
    return [];
  }

  Stream<List<ChatMessage>> getMessagesStream(String currentUserId, {bool isVet = false}) {
    if (_supabaseService.isInitialized) {
      if (isVet) {
        return _supabaseService.client
            .from('chat_messages')
            .stream(primaryKey: ['id'])
            .order('timestamp', ascending: true)
            .map((list) => list.map((map) => ChatMessage.fromMap(map)).toList());
      } else {
        // stream() doesn't support complex .or() filters easily in all versions,
        // but for this simple app, we'll just fetch all and filter in Dart if needed,
        // or just use the same stream if RLS handles the filtering.
        // Since RLS is enabled, the database automatically filters out messages the user shouldn't see!
        return _supabaseService.client
            .from('chat_messages')
            .stream(primaryKey: ['id'])
            .order('timestamp', ascending: true)
            .map((list) => list.map((map) => ChatMessage.fromMap(map)).toList());
      }
    }
    return const Stream.empty();
  }

  Future<ChatMessage> sendTextMessage(String senderId, String text) async {
    final msg = ChatMessage(
      senderId: senderId,
      content: text,
      messageType: MessageType.text,
      timestamp: DateTime.now(),
    );

    if (_supabaseService.isInitialized) {
      final response = await _supabaseService.client
          .from('chat_messages')
          .insert(msg.toMap())
          .select()
          .single();
      return ChatMessage.fromMap(response);
    }
    throw Exception('Supabase is not initialized');
  }

  Future<ChatMessage?> sendImageMessage(String senderId, File imageFile) async {
    // 1. Upload image file to Supabase Storage ('chat-images' bucket)
    final imageUrl = await _supabaseService.uploadChatImage(imageFile, senderId);
    
    if (imageUrl == null) {
      debugPrint('Failed to upload image to Supabase Storage');
      return null;
    }

    final msg = ChatMessage(
      senderId: senderId,
      content: 'Shared an image',
      imageUrl: imageUrl,
      messageType: MessageType.image,
      timestamp: DateTime.now(),
    );

    if (_supabaseService.isInitialized) {
      final response = await _supabaseService.client
          .from('chat_messages')
          .insert(msg.toMap())
          .select()
          .single();
      return ChatMessage.fromMap(response);
    }
    throw Exception('Supabase is not initialized');
  }
}
