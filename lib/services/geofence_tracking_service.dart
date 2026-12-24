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

  // Teacher manual map location set karta hai — backend active geofence
  // tasks ke region/radius se match karke IN / OUT trigger karega.
  static Future<Map<String, dynamic>> setManualLocation({
    required int facultyAccountId,
    required double latitude,
    required double longitude,
  }) async {
    final res = await ApiService.post('/api/tracking/set-location', {
      'facultyAccountId': facultyAccountId,
      'latitude': latitude,
      'longitude': longitude,
    });
    return res as Map<String, dynamic>;
  }

  // ─────────────────────────────────────────────────────────────
  // YAHAN SE LIVE LOCATION TRACKING KA PURANA CODE SHURU HOTA HAI
  // (Automatic/periodic GPS matching — ab manual "Set Location"
  //  flow use hota hai, is liye yeh code comment kar diya gaya hai.
  //  Delete nahi kiya, sirf reference ke liye mehfooz hai.)
  // ─────────────────────────────────────────────────────────────
  /*
  // Yeh method teacher ka live GPS point backend ko bhejkar geofence match karta tha.
  static Future<Map<String, dynamic>> checkRegion({
    // Faculty account id — kis teacher ke tasks check karne hain.
    required int facultyAccountId,
    // Live GPS latitude jo GeofenceTrackingService se aati thi.
    required double currentLatitude,
    // Live GPS longitude jo GeofenceTrackingService se aati thi.
    required double currentLongitude,
  }) async {
    // Purana live "check-region" endpoint call karta tha.
    final res = await ApiService.post('/api/tracking/check-region', {
      // Teacher ki id request body mein bhejta tha.
      'facultyAccountId': facultyAccountId,
      // Live latitude request body mein bhejta tha.
      'currentLatitude': currentLatitude,
      // Live longitude request body mein bhejta tha.
      'currentLongitude': currentLongitude,
    });
    // Backend ka JSON response map ki form mein return karta tha.
    return res as Map<String, dynamic>;
  }
  */
  // ─────────────────────────────────────────────────────────────
  // YAHAN PAR LIVE LOCATION TRACKING KA PURANA CODE KHATAM HOTA HAI
  // ─────────────────────────────────────────────────────────────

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