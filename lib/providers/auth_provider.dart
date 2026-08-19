import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../repositories/user_repository.dart';

class AuthProvider with ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;
  final UserRepository _userRepository = UserRepository();

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null;

  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userEmail = prefs.getString('demo_current_user');

      if (userEmail != null) {
        _currentUser = await _userRepository.login(email: userEmail);
      } else {
        _currentUser = null;
      }
    } catch (e) {
      debugPrint('Auth status check error: $e');
      _currentUser = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final user = await _userRepository.login(email: email, password: password);
      if (user != null) {
        _currentUser = user;
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<bool> register(String fullName, String email, String password, String role) async {
    _isLoading = true;
    notifyListeners();

    try {
      final user = User(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
      );

      final registeredUser = await _userRepository.register(user);
      if (registeredUser != null) {
        _currentUser = registeredUser;
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> completeSetup() async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(setupComplete: true);
      await _userRepository.updateSetupComplete(_currentUser!.id ?? '', true);
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _userRepository.logout();
    _currentUser = null;
    notifyListeners();
  }
}
