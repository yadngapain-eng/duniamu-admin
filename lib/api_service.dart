import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'https://duniamu.my.id/api/admin';

  static Future<Map<String, dynamic>> get(String path) async {
    try {
      final res = await http.get(Uri.parse('$baseUrl$path'))
          .timeout(const Duration(seconds: 20));
      return jsonDecode(res.body);
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 20));
      return jsonDecode(res.body);
    } catch (e) {
      return {'error': e.toString()};
    }
  }
}
