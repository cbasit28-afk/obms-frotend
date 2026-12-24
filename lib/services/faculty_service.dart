import 'api_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_strings.dart';

class FacultyService {
  // GET /api/Tasks/byfaculty/{facultyId}
  static Future<List<dynamic>> getOfficeBoysByFaculty(int facultyId) async {
    final response = await ApiService.get('/api/Tasks/byfaculty/$facultyId');
    return response as List<dynamic>;
  }

  // POST /api/tasks/createTask
  // taskMode: 'now' or 'later'
  // scheduledAt: required only when taskMode == 'later'
  
static Future<Map<String, dynamic>> createTask({
  required int facultyAccountId,
  required int officeBoyAccountId,
  required int locationId,
  required String description,
  required String taskMode,
  String? scheduledAt,
  String? imagePath,
  // Sirf Quick Task Add screen true bhejti hai.
  // Normal Assign Task isay false/empty rakhti hai.
  bool enforceDestinationRadius = false,
}) async {
  final uri = Uri.parse(
    '${AppStrings.baseUrl}/api/tasks/createTask',
  );

  final req = http.MultipartRequest('POST', uri);

  req.fields['FacultyAccountId'] =
      facultyAccountId.toString();

  req.fields['OfficeBoyAccountId'] =
      officeBoyAccountId.toString();

  req.fields['LocationId'] =
      locationId.toString();

  req.fields['Description'] = description;

  req.fields['TaskMode'] = taskMode;

  // Quick Add ke liye backend ko batao ke 50m rule lagana hai.
  if (enforceDestinationRadius) {
    req.fields['EnforceDestinationRadius'] = 'true';
  }

  if (scheduledAt != null && scheduledAt.isNotEmpty) {
    req.fields['ScheduledAt'] = scheduledAt;
  }

  if (imagePath != null && imagePath.isNotEmpty) {
    req.files.add(
      await http.MultipartFile.fromPath(
        'Image',
        imagePath,
      ),
    );
  }

  final streamed = await req.send();

  final res = await http.Response.fromStream(streamed);

  Map<String, dynamic> body = {};

  try {
    body = jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {}

  if (res.statusCode >= 200 && res.statusCode < 300) {
    return body;
  }

  throw Exception(
    body['message'] ??
        'Failed to create task (${res.statusCode})',
  );
}


  // PUT /api/tasks/{id}/rate
  static Future<void> rateTask({
    required int taskId,
    required int rating,
    required String remarks,
  }) async {
    await ApiService.put('/api/tasks/$taskId/rate', body: {
      'rating': rating,
      'remarks': remarks,
    });
  }

  // GET /api/Tasks/locations
  static Future<List<dynamic>> getLocations() async {
    final response = await ApiService.get('/api/Tasks/locations');
    return response as List<dynamic>;
  }

    // 👇 YEH NAYA METHOD YAHAN ADD KARO 👇
  // POST /api/Tasks/locations
  static Future<Map<String, dynamic>> addLocation({
    required String name,
    required double latitude,
    required double longitude,
  }) async {
    final response = await ApiService.post('/api/Tasks/Addlocations', {
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
    });
    return response as Map<String, dynamic>;
  }
  // 👆 NAYA METHOD KHATAM 👆

  // GET /api/Tasks/{id}
  static Future<Map<String, dynamic>> getTaskById(int taskId) async {
    final response = await ApiService.get('/api/Tasks/$taskId');
    return response as Map<String, dynamic>;
  }

  // GET /api/Tasks/TaskAllShow/{facultyId}
  static Future<Map<String, dynamic>> getFacultyTasks(int facultyId) async {
    final response = await ApiService.get('/api/Tasks/TaskAllShow/$facultyId');
    return response as Map<String, dynamic>;
  }

  // PUT /api/Tasks/{id}/description
  // Sirf Pending ya In Progress task edit ho sakta hai.
  static Future<Map<String, dynamic>> updateTaskDescription({
    required int taskId,
    required int facultyAccountId,
    required String description,
  }) async {
    final response = await ApiService.put(
      '/api/Tasks/$taskId/description',
      body: {
        'facultyAccountId': facultyAccountId,
        'description': description,
      },
    );
    return response as Map<String, dynamic>;
  }
}