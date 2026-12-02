//import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_strings.dart';

class ApiService {
  static const String baseUrl = AppStrings.baseUrl;

  // Custom HTTP client that ignores SSL certificate errors (dev only)
  // static http.Client getClient() {
  //   final client = _DevHttpClient();
  //   return client;
  // }
  static http.Client getClient() {
  return http.Client();  // <-- SIMPLE CLIENT RETURN KARO
}

  // GET request
  static Future<dynamic> get(String endpoint) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await getClient().get(  // yah pr object return ho rha hai getClient  hhtp.client ka client.get()
        uri,
        headers: {'Content-Type': 'application/json'},
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  // POST request
  static Future<dynamic> post(String endpoint, Map<String, dynamic> body) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await getClient().post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  // PUT request
  static Future<dynamic> put(String endpoint, {Map<String, dynamic>? body}) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await getClient().put(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body != null ? jsonEncode(body) : null,
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  static dynamic _handleResponse(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    } else if (response.statusCode == 401) {
      throw Exception(AppStrings.invalidCredentials);
    } else if (response.statusCode == 404) {
      throw Exception('Not found');
    } else {
      final msg = decoded['message'] ?? AppStrings.error;
      throw Exception(msg);
    }
  }
}

// This class bypasses SSL certificate check — only for local dev/testing
