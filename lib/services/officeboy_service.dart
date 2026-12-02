import 'api_service.dart';

class OfficeBoyService {
  // GET /api/OfficeBoy/{id}/tasks
  static Future<List<dynamic>> getMyTasks(int officeBoyId) async {
    final response =
        await ApiService.get('/api/OfficeBoy/$officeBoyId/tasks');
    return response as List<dynamic>;
  }

  static Future<List<dynamic>> getMyTasksSchedule(int officeBoyId) async {
    final response =
        await ApiService.get('/api/OfficeBoy/$officeBoyId/tasksSchedule');
    return response as List<dynamic>;
  }


  // PUT /api/tasks/{id}/complete
  static Future<void> completeTask(int taskId) async {
    await ApiService.put('/api/tasks/$taskId/complete');
  }
    // PUT /api/tasks/{id}/start
  // START: Start Task
  static Future<void> startTask(int taskId) async {
    await ApiService.put('/api/tasks/$taskId/start');
  }
  // END: Start Task
  
}