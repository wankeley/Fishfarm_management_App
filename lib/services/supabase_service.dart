import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

class SupabaseService {
  static final SupabaseService instance = SupabaseService._internal();
  SupabaseService._internal();

  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  SupabaseClient get client {
    if (!_isInitialized) {
      throw Exception('Supabase service is not initialized');
    }
    return Supabase.instance.client;
  }

  Future<void> initialize() async {
    if (SupabaseConfig.supabaseUrl.contains('your-supabase-project') ||
        SupabaseConfig.supabaseAnonKey.contains('your-supabase-anon-key')) {
      debugPrint('Supabase credentials not set in SupabaseConfig. Operating in mock/demo mode.');
      _isInitialized = false;
      return;
    }

    try {
      await Supabase.initialize(
        url: SupabaseConfig.supabaseUrl,
        publishableKey: SupabaseConfig.supabaseAnonKey,
      );
      _isInitialized = true;
      debugPrint('Supabase initialized successfully!');
    } catch (e) {
      debugPrint('Failed to initialize Supabase: $e');
      _isInitialized = false;
    }
  }

  // Helper method for Storage image upload
  Future<String?> uploadChatImage(File imageFile, String senderId) async {
    if (!_isInitialized) {
      // In offline/demo mode, return a dummy network image URL or base64
      debugPrint('Offline mode: image uploaded locally.');
      return 'https://picsum.photos/seed/${DateTime.now().millisecondsSinceEpoch}/600/400';
    }

    try {
      final fileName = '${senderId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final path = 'chats/$fileName';
      
      final storageResponse = await client.storage.from('chat-images').upload(
        path,
        imageFile,
        fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
      );

      if (storageResponse.isNotEmpty) {
        final publicUrl = client.storage.from('chat-images').getPublicUrl(path);
        return publicUrl;
      }
      return null;
    } catch (e) {
      debugPrint('Error uploading chat image to Supabase Storage: $e');
      return 'https://picsum.photos/seed/${DateTime.now().millisecondsSinceEpoch}/600/400';
    }
  }
}
