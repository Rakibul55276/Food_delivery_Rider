import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class AuthService {
  static Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/register'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 && data['token'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('rider_token', data['token']);
      return true;
    }

    return false;
  }

  static Future<bool> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/login'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['token'] != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('rider_token', data['token']);
      return true;
    }

    return false;
  }

  static Future<String?> token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('rider_token');
  }

  static Future<bool?> getAvailability() async {
    final riderToken = await token();

    if (riderToken == null) return null;

    final response = await http.get(
      Uri.parse('${ApiConfig.rootUrl}/api/rider/profile'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $riderToken',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      final value = data['rider']?['rider']?['is_available'];

      return value == 1 || value == true || value == '1';
    }

    return null;
  }

  static Future<bool> updateAvailability(bool isAvailable) async {
    final riderToken = await token();

    if (riderToken == null) return false;

    final response = await http.patch(
      Uri.parse('${ApiConfig.rootUrl}/api/rider/availability'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $riderToken',
      },
      body: jsonEncode({
        'is_available': isAvailable,
      }),
    );

    return response.statusCode == 200;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('rider_token');
  }
}