import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class ApiService {
  // Use 10.0.2.2 for Android Emulator to access localhost of the host machine.
  // Use http://localhost:8080 for iOS Simulator or Web.
  // Use your machine's LAN IP (e.g., 192.168.1.x) for physical devices.
  static const String baseUrl = 'http://10.0.2.2:8080/api';

  Future<User?> login(String email, String password) async {
    final url = Uri.parse('$baseUrl/auth/login');
    
    // Using Basic Auth headers as we configured httpBasic in Spring Security
    String basicAuth = 'Basic ${base64Encode(utf8.encode('$email:$password'))}';
    
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': basicAuth,
        },
        body: jsonEncode({'email': email, 'password': password}), 
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final user = User.fromJson(data);
        
        // Save auth data
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_header', basicAuth);
        await prefs.setString('user_data', jsonEncode(data));
        
        return user;
      } else {
        throw Exception('Login failed: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Login error: $e');
      rethrow;
    }
  }

  Future<User?> register(String fullName, String email, String password, String role) async {
    final url = Uri.parse('$baseUrl/auth/register');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fullName': fullName,
          'email': email,
          'password': password,
          'role': role,
        }),
      );

      if (response.statusCode == 200) {
        // Registration successful
        // Optionally auto-login or return user if API returns it
        // Our API returns {message, userId}, so we might need to login after
        return null; // or parse if API returns user
      } else {
        final error = jsonDecode(response.body)['error'] ?? 'Registration failed';
        throw Exception(error);
      }
    } catch (e) {
      debugPrint('Registration error: $e');
      rethrow;
    }
  }
  
  static Future<String?> getAuthHeader() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_header');
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_header');
    await prefs.remove('user_data');
  }
}
