import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseService instance = SupabaseService._internal();
  SupabaseService._internal();

  // Pass via --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
  static const String _supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String _supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  bool get isDemoMode => !_isInitialized;

  SupabaseClient get client {
    if (!_isInitialized) {
      throw Exception('Supabase service is not initialized');
    }
    return Supabase.instance.client;
  }

  Future<void> initialize() async {
    final hasValidUrl = _supabaseUrl.isNotEmpty &&
        !_supabaseUrl.contains('your-supabase-project') &&
        !_supabaseUrl.contains('YOUR_SUPABASE_PROJECT_ID');
    final hasValidKey = _supabaseAnonKey.isNotEmpty &&
        !_supabaseAnonKey.contains('your-supabase-anon-key') &&
        !_supabaseAnonKey.contains('YOUR_SUPABASE_ANON_KEY');

    if (!hasValidUrl || !hasValidKey) {
      debugPrint(
        'Running in Local SQLite Demo Mode (no Supabase credentials provided).',
      );
      _isInitialized = false;
      return;
    }

    try {
      await Supabase.initialize(
        url: _supabaseUrl,
        publishableKey: _supabaseAnonKey,
      );
      _isInitialized = true;
      debugPrint('Supabase initialized successfully!');
    } catch (e) {
      debugPrint('Failed to initialize Supabase: $e');
      _isInitialized = false;
    }
  }

  /// Upload chat image to Supabase Storage, or keep a local file reference in demo mode.
  Future<String?> uploadChatImage(File imageFile, String senderId) async {
    if (!_isInitialized) {
      debugPrint('Demo/offline mode: keeping local image path.');
      return 'local:${imageFile.path}';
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
        return client.storage.from('chat-images').getPublicUrl(path);
      }
      return 'local:${imageFile.path}';
    } catch (e) {
      debugPrint('Error uploading chat image to Supabase Storage: $e');
      return 'local:${imageFile.path}';
    }
  }
}
