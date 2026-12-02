import 'api_service.dart';

class GeofenceTrackingService {

  // Teacher geofence task banata hai
  static Future<void> setLocationTask({
    required int facultyAccountId,
    required int officeBoyAccountId,
    required String taskDescription,
    required double radiusMeters,
    required String triggerType,   // "IN" or "OUT"
  }) async {
    await ApiService.post('/api/tracking/set-location-task', {
      'facultyAccountId':   facultyAccountId,
      'officeBoyAccountId': officeBoyAccountId,
      'taskDescription':    taskDescription,
      'radiusMeters':       radiusMeters,
      'triggerType':        triggerType,
    });
  }

  // Teacher current location bhejta hai — backend check karega
  static Future<Map<String, dynamic>> checkRegion({
    required int facultyAccountId,
    required double currentLatitude,
    required double currentLongitude,
  }) async {
    final res = await ApiService.post('/api/tracking/check-region', {
      'facultyAccountId': facultyAccountId,
      'currentLatitude':  currentLatitude,
      'currentLongitude': currentLongitude,
    });
    return res as Map<String, dynamic>;
  }

  // OfficeBoy ke geofence tasks (Pending + Triggered)
  static Future<List<dynamic>> getOBGeofenceTasks(int officeBoyId) async {
    final res = await ApiService.get(
        '/api/tracking/ob-geofence-tasks/$officeBoyId');
    return res as List<dynamic>;
  }

  // Faculty ke sare geofence tasks (history)
  static Future<List<dynamic>> getFacultyTasks(int facultyId) async {
    final res = await ApiService.get('/api/tracking/faculty-task/$facultyId');
    return res as List<dynamic>;
  }

  // OfficeBoy task complete kare
  static Future<void> completeGeofenceTask(int id) async {
    await ApiService.put('/api/tracking/complete-geofence/$id');
  }
}