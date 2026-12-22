import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../database/database_helper.dart';
import '../models/user_model.dart';
import '../services/supabase_service.dart';

class UserRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  static const String _userKey = 'demo_current_user';
  static const String _setupKey = 'demo_setup_complete';

  Future<User?> login({required String email, String? password}) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (_supabaseService.isInitialized) {
      if (password != null) {
        final response = await _supabaseService.client.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );

        if (response.user != null) {
          final profileData = await _supabaseService.client
              .from('profiles')
              .select()
              .eq('id', response.user!.id)
              .maybeSingle();

          User user;
          if (profileData != null) {
            user = User.fromMap(profileData);
          } else {
            user = User(
              id: response.user!.id,
              fullName: response.user!.userMetadata?['full_name'] ?? 'Farmer',
              email: response.user!.email ?? email.trim(),
            );
            await _supabaseService.client.from('profiles').insert(user.toMap());
          }

          await _cacheUserLocally(user, password: password);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_userKey, user.email);
          await prefs.setBool(_setupKey, user.setupComplete);
          return user;
        }
      } else {
        final session = _supabaseService.client.auth.currentSession;
        if (session != null) {
          final profileData = await _supabaseService.client
              .from('profiles')
              .select()
              .eq('id', session.user.id)
              .maybeSingle();
          if (profileData != null) {
            final user = User.fromMap(profileData);
            await _cacheUserLocally(user);
            return user;
          }
        }
      }
      return null;
    }

    // Local SQLite Demo Mode
    final db = await _dbHelper.database;
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    final row = rows.first;
    if (password != null && row['password'] != password) {
      return null;
    }

    final user = User.fromMap(row);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, user.email);
    await prefs.setBool(_setupKey, user.setupComplete);
    return user;
  }

  Future<User?> register(User user) async {
    if (_supabaseService.isInitialized) {
      final response = await _supabaseService.client.auth.signUp(
        email: user.email.trim(),
        password: user.password ?? 'Password123!',
        data: {
          'full_name': user.fullName.trim(),
          'role': user.role,
          'phone_number': user.phoneNumber,
        },
      );

      if (response.user != null) {
        final newUser = user.copyWith(id: response.user!.id);
        await _cacheUserLocally(newUser, password: user.password ?? '');
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userKey, newUser.email);
        await prefs.setBool(_setupKey, newUser.setupComplete);
        return newUser;
      }
      return null;
    }

    // Local SQLite Demo Mode
    final db = await _dbHelper.database;
    final existing = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [user.email.trim().toLowerCase()],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw Exception('An account with this email already exists.');
    }

    final isVet = user.role.toUpperCase() == 'VET' || user.role.toUpperCase() == 'EXPERT';
    final newUser = user.copyWith(
      id: user.id ?? 'user-${DateTime.now().millisecondsSinceEpoch}',
      email: user.email.trim().toLowerCase(),
      fullName: user.fullName.trim(),
      setupComplete: isVet,
    );

    final row = DatabaseHelper.toSqliteRow(newUser.toMap());
    row['password'] = user.password ?? 'password123';
    row['active'] = 1;

    await db.insert('users', row, conflictAlgorithm: sqflite.ConflictAlgorithm.abort);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, newUser.email);
    await prefs.setBool(_setupKey, newUser.setupComplete);
    return newUser;
  }

  Future<User?> getUserById(String id) async {
    if (_supabaseService.isInitialized) {
      try {
        final data = await _supabaseService.client
            .from('profiles')
            .select()
            .eq('id', id)
            .maybeSingle();
        if (data != null) {
          final user = User.fromMap(data);
          await _cacheUserLocally(user);
          return user;
        }
      } catch (e) {
        debugPrint('Supabase getUserById fallback to SQLite: $e');
      }
    }

    final db = await _dbHelper.database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isNotEmpty) {
      return User.fromMap(rows.first);
    }
    return null;
  }

  Future<List<User>> getAllUsers() async {
    if (_supabaseService.isInitialized) {
      try {
        final data = await _supabaseService.client.from('profiles').select();
        final users = (data as List).map((m) => User.fromMap(m)).toList();
        for (final user in users) {
          await _cacheUserLocally(user);
        }
        return users;
      } catch (e) {
        debugPrint('Supabase getAllUsers fallback to SQLite: $e');
      }
    }

    final db = await _dbHelper.database;
    final rows = await db.query('users', orderBy: 'full_name ASC');
    return rows.map((m) => User.fromMap(m)).toList();
  }

  Future<void> updateSetupComplete(String userId, bool complete) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_setupKey, complete);

    final db = await _dbHelper.database;
    await db.update(
      'users',
      {'setup_complete': complete ? 1 : 0},
      where: 'id = ?',
      whereArgs: [userId],
    );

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
      await prefs.remove(_setupKey);
    }
  }

  Future<void> _cacheUserLocally(User user, {String password = ''}) async {
    if (user.id == null) return;
    final db = await _dbHelper.database;
    final row = DatabaseHelper.toSqliteRow(user.toMap());
    row['password'] = password;
    row['active'] = user.active ? 1 : 0;
    await db.insert('users', row, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }
}
