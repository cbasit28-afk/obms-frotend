import 'api_service.dart';

class FacultyService {
  // GET /api/officeboys/byfaculty/{facultyId}
  static Future<List<dynamic>> getOfficeBoysByFaculty(int facultyId) async {
    final response = await ApiService.get('/api/Tasks/byfaculty/$facultyId');
    return response as List<dynamic>;
  }

  // POST /api/tasks
  static Future<Map<String, dynamic>> createTask({
    required int facultyAccountId,
    required int officeBoyAccountId,
    required int locationId,
    required String description,
  }) async {
    final response = await ApiService.post('/api/Tasks', {
      'facultyAccountId': facultyAccountId,
      'officeBoyAccountId': officeBoyAccountId,
      'locationId': locationId,
      'description': description,
    });
    return response as Map<String, dynamic>;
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

  // GET /api/locations
  static Future<List<dynamic>> getLocations() async {
    final response = await ApiService.get('/api/Tasks/locations');
    return response as List<dynamic>;
  }

  // GET /api/Tasks/{id}  (Single Task Detail)
  static Future<Map<String, dynamic>> getTaskById(int taskId) async {
    final response = await ApiService.get('/api/Tasks/$taskId');
    return response as Map<String, dynamic>;
  }

  // GET /api/Tasks/TaskAllShow/{facultyId}
  // Returns all, pending, completed lists + stats
  static Future<Map<String, dynamic>> getFacultyTasks(int facultyId) async {
    final response = await ApiService.get('/api/Tasks/TaskAllShow/$facultyId');
    return response as Map<String, dynamic>;
  }
}