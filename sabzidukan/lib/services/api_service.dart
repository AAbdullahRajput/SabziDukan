import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_storage.dart';

class ApiService {
  // Change this to your PC's IP address when testing on emulator
  static const String baseUrl = 'http://10.0.2.2:3000/api';

  // ── REGISTER ──────────────────────────────────────────
  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String phone,
    required String nickname,
    required String password,
    required bool isVendor,
    String? vendorName,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fullName': fullName,
          'phone': phone,
          'nickname': nickname,
          'password': password,
          'isVendor': isVendor.toString(),
          'vendorName': vendorName ?? '',
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 && data['success'] == true) {
        await AuthStorage.saveLoginData(
          token: data['data']['token'],
          role: data['data']['role'],
          uniqueId: data['data']['uniqueId'],
          fullName: data['data']['fullName'],
          phone: data['data']['phone'],
        );
      }

      return data;
    } catch (e) {
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  // ── LOGIN ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'identifier': identifier,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        await AuthStorage.saveLoginData(
          token: data['data']['token'],
          role: data['data']['role'],
          uniqueId: data['data']['uniqueId'],
          fullName: data['data']['fullName'],
          phone: data['data']['phone'],
        );
      }

      return data;
    } catch (e) {
      return {
        'success': false,
        'message': 'Connection failed. Check your internet connection.',
      };
    }
  }

  // ── RESET PASSWORD ─────────────────────────────────────
  static Future<Map<String, dynamic>> resetPassword({
    required String phone,
    required String newPassword,
    required String firebaseToken,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': phone,
          'newPassword': newPassword,
          'firebaseToken': firebaseToken,
        }),
      );

      return jsonDecode(response.body);
    } catch (e) {
      return {
        'success': false,
        'message': 'Connection failed. Check your internet connection.',
      };
    }
  }

  // ── GET AUTH HEADER ────────────────────────────────────
  static Future<Map<String, String>> getAuthHeader() async {
    final token = await AuthStorage.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }
}