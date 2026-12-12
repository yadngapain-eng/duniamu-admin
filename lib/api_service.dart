import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'https://duniamu.my.id/api';

  static Future<Map<String, dynamic>> get(String path, {bool isAdmin = true}) async {
    final fullUrl = isAdmin ? '$baseUrl/admin$path' : '$baseUrl$path';
    try {
      final res = await http.get(
        Uri.parse(fullUrl),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body);
      }
      return {'error': 'Server error (HTTP ${res.statusCode})'};
    } catch (e) {
      return {'error': 'Gagal terhubung: $e'};
    }
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body, {bool isAdmin = true}) async {
    final fullUrl = isAdmin ? '$baseUrl/admin$path' : '$baseUrl$path';
    try {
      final res = await http.post(
        Uri.parse(fullUrl),
        headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body);
      }
      return {'error': 'Server error (HTTP ${res.statusCode})'};
    } catch (e) {
      return {'error': 'Gagal terhubung: $e'};
    }
  }
}
