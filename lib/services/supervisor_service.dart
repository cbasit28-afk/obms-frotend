import 'api_service.dart';

class SupervisorService {
  // GET /api/supervisor/dashboard
  static Future<Map<String, dynamic>> getDashboard() async {
    final response = await ApiService.get('/api/supervisor/dashboard');
    return response as Map<String, dynamic>;
  }

  // GET /api/supervisor/floors
  static Future<List<dynamic>> getFloors() async {
    final response = await ApiService.get('/api/supervisor/floors');
    return response as List<dynamic>;
  }

  // GET /api/supervisor/officeboys
  static Future<List<dynamic>> getOfficeBoys() async {
    final response = await ApiService.get('/api/supervisor/officeboys');
    return response as List<dynamic>;
  }

  // GET /api/supervisor/faculty
  static Future<List<dynamic>> getFaculty() async {
    final response = await ApiService.get('/api/supervisor/faculty');
    return response as List<dynamic>;
  }

  // GET /api/tasks/completed  (for feedback screen)
  static Future<List<dynamic>> getCompletedTasks() async {
    final response = await ApiService.get('/api/tasks/completed');
    return response as List<dynamic>;
  }

  // static Future<List<dynamic>> getOfficesByFloor(int floorId) async {
  //   final response = await ApiService.get('/api/supervisor/floors/$floorId/offices');
  //   return response as List<dynamic>;
  // }

  static Future<List<dynamic>> getOfficesByFloor(int floorId) async {
  final response = await ApiService.get('/api/Supervisor/FloorOffices?id=$floorId'); // ✅ correct endpoint
  return response as List<dynamic>;
}
// GET /api/tasks/completed — all rated tasks
// static Future<List<dynamic>> getRatedTasks() async {
//   final response = await ApiService.get('/api/tasks/completed');
//   return response as List<dynamic>;
// }

// GET /api/tasks/poor-feedback
static Future<List<dynamic>> getPoorFeedback() async {
  final response = await ApiService.get('/api/Tasks/poor-feedback');
  return response as List<dynamic>;
}

// GET /api/Supervisor/officeboy-reviews
// Ranked average rating + performance summary for every office boy
static Future<List<dynamic>> getOfficeBoyReviews() async {
  final response = await ApiService.get('/api/Supervisor/officeboy-reviews');
  return response as List<dynamic>;
}

}

