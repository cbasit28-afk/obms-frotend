import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_strings.dart';
import 'api_service.dart';

class ProfileService {
  static Future<Map<String, dynamic>> getProfile(int id) async {
    final res = await ApiService.get('/api/account/profile/$id');
    return res as Map<String, dynamic>;
  }

  /// Multipart upload. Returns new imagePath.
  static Future<String> uploadImage(int id, String filePath) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${AppStrings.baseUrl}/api/account/upload-profile-image/$id'),
    );
    request.files.add(await http.MultipartFile.fromPath('image', filePath));

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      String msg = 'Upload failed';
      try { msg = jsonDecode(body)['message'] ?? msg; } catch (_) {}
      throw Exception(msg);
    }
    return jsonDecode(body)['imagePath'] as String;
  }
}