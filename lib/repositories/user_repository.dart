import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/supabase_service.dart';

class UserRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;

  // Local fallback storage keys
  static const String _userKey = 'demo_current_user';

  Future<User?> login({required String email, String? password}) async {
    if (_supabaseService.isInitialized) {
      if (password != null) {
        final response = await _supabaseService.client.auth.signInWithPassword(
          email: email,
          password: password,
        );

        if (response.user != null) {
          final profileData = await _supabaseService.client
              .from('profiles')
              .select()
              .eq('id', response.user!.id)
              .maybeSingle();

          if (profileData != null) {
            final user = User.fromMap(profileData);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_userKey, email);
            await prefs.setBool('demo_setup_complete', user.setupComplete);
            return user;
          } else {
            // Create profile record if missing
            final newUser = User(
              id: response.user!.id,
              fullName: response.user!.userMetadata?['full_name'] ?? 'Farmer',
              email: response.user!.email ?? email,
            );
            await _supabaseService.client.from('profiles').insert(newUser.toMap());
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_userKey, email);
            await prefs.setBool('demo_setup_complete', false);
            return newUser;
          }
        }
      } else {
        // Handle persistent session if available in Supabase client
        final session = _supabaseService.client.auth.currentSession;
        if (session != null) {
          final profileData = await _supabaseService.client
              .from('profiles')
              .select()
              .eq('id', session.user.id)
              .maybeSingle();
          if (profileData != null) return User.fromMap(profileData);
        }
      }
    } else {
      throw Exception('Supabase is not initialized');
    }
    return null;
  }

  Future<User?> register(User user) async {
    if (_supabaseService.isInitialized) {
      final response = await _supabaseService.client.auth.signUp(
        email: user.email,
        password: user.password ?? 'Password123!',
        data: {
          'full_name': user.fullName,
          'role': user.role,
          'phone_number': user.phoneNumber,
        },
      );

      if (response.user != null) {
        final newUser = user.copyWith(id: response.user!.id);
        return newUser;
      }
    } else {
      throw Exception('Supabase is not initialized');
    }
    return null;
  }

  Future<User?> getUserById(String id) async {
    if (_supabaseService.isInitialized) {
      final data = await _supabaseService.client
          .from('profiles')
          .select()
          .eq('id', id)
          .maybeSingle();
      if (data != null) return User.fromMap(data);
    }
    return null;
  }

  Future<void> updateSetupComplete(String userId, bool complete) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('demo_setup_complete', complete);

    if (_supabaseService.isInitialized) {
      await _supabaseService.client
          .from('profiles')
          .update({'setup_complete': complete})
          .eq('id', userId);
    }
  }

  Future<void> logout() async {
    try {
      if (_supabaseService.isInitialized) {
        await _supabaseService.client.auth.signOut();
      }
    } catch (e) {
      debugPrint('Supabase sign out error: $e');
    } finally {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_userKey);
      await prefs.remove('demo_setup_complete');
    }
  }
}
