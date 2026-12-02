import 'api_service.dart';

class TrackingService {

  // OB apni location share kare — Pending button pe
  static Future<void> updateOBLocation({
    required int officeBoyAccountId,
    required int taskId,
    required double latitude,
    required double longitude,
    required String locationName,
  }) async {
    await ApiService.post('/api/tracking/ob-location', {
      'officeBoyAccountId': officeBoyAccountId,
      'taskId':             taskId,
      'currentLatitude':    latitude,
      'currentLongitude':   longitude,
      'locationName':       locationName,
    });
  }

  // Faculty ke floor ke tamam OBs ki locations
  static Future<List<dynamic>> getOBLocations(
      int facultyId) async {
    final res = await ApiService.get(
        '/api/tracking/ob-locations/$facultyId');
    return res as List<dynamic>;
  }

  // Faculty arrival/departure task save kare
  static Future<void> setFacultyTask({
    required int facultyAccountId,
    required String taskType,
    required String taskDescription,
    required double selectedLatitude,
    required double selectedLongitude,
  }) async {
    await ApiService.post('/api/tracking/set-location-task', {
      'facultyAccountId':  facultyAccountId,
      'taskType':          taskType,
      'taskDescription':   taskDescription,
      'selectedLatitude':  selectedLatitude,
      'selectedLongitude': selectedLongitude,
    });
  }

  // Region check — teacher andar hai ya bahar
  static Future<Map<String, dynamic>> checkRegion({
    required int facultyAccountId,
    required double currentLatitude,
    required double currentLongitude,
  }) async {
    final res = await ApiService.post(
        '/api/tracking/check-region', {
      'facultyAccountId': facultyAccountId,
      'currentLatitude':  currentLatitude,
      'currentLongitude': currentLongitude,
    });
    return res as Map<String, dynamic>;
  }

  // Faculty ka saved task nikalo
  static Future<List<dynamic>> getFacultyTask(
      int facultyId) async {
    final res = await ApiService.get(
        '/api/tracking/faculty-task/$facultyId');
    return res as List<dynamic>;
  }
}