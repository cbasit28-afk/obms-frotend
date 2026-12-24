import 'api_service.dart';

class TrackingService {

  // ─────────────────────────────────────────────────────────────
  // YAHAN SE LIVE LOCATION TRACKING KA PURANA CODE SHURU HOTA HAI
  // (Office Boy ki live location share/list karna. Backend par yeh
  //  endpoints maujood nahi hain aur ab manual "Set Location" flow
  //  use hota hai, is liye yeh code comment kar diya gaya hai.)
  // ─────────────────────────────────────────────────────────────
  /*
  // OB apni location share kare — Pending button pe
  static Future<void> updateOBLocation({ // Office Boy location update method.
    // Kis office boy ki location hai.
    required int officeBoyAccountId,
    // Kis task ke against location hai.
    required int taskId,
    // Current latitude.
    required double latitude,
    // Current longitude.
    required double longitude,
    // Location ka readable naam.
    required String locationName,
  }) async {
    // Purana (backend par maujood nahi) OB location endpoint call karta tha.
    await ApiService.post('/api/tracking/ob-location', {
      // Office boy id request body mein.
      'officeBoyAccountId': officeBoyAccountId,
      // Task id request body mein.
      'taskId':             taskId,
      // Latitude request body mein.
      'currentLatitude':    latitude,
      // Longitude request body mein.
      'currentLongitude':   longitude,
      // Location name request body mein.
      'locationName':       locationName,
    });
  }

  // Faculty ke floor ke tamam OBs ki locations
  static Future<List<dynamic>> getOBLocations( // Faculty ke OBs ki live locations fetch karta tha.
      int facultyId) async {
    // Purana OB locations list endpoint call karta tha.
    final res = await ApiService.get(
        '/api/tracking/ob-locations/$facultyId');
    // Response ko list mein cast karke return karta tha.
    return res as List<dynamic>;
  }
  */
  // ─────────────────────────────────────────────────────────────
  // YAHAN PAR LIVE LOCATION TRACKING KA PURANA CODE KHATAM HOTA HAI
  // ─────────────────────────────────────────────────────────────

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

  // ─────────────────────────────────────────────────────────────
  // YAHAN SE LIVE LOCATION TRACKING KA PURANA CODE SHURU HOTA HAI
  // (Purana automatic region-matching call. Backend ka check-region
  //  endpoint bhi comment kar diya gaya hai, is liye yeh bhi disabled.)
  // ─────────────────────────────────────────────────────────────
  /*
  // Region check — teacher andar hai ya bahar
  static Future<Map<String, dynamic>> checkRegion({ // Live point se geofence match karta tha.
    // Faculty account id.
    required int facultyAccountId,
    // Current/live latitude.
    required double currentLatitude,
    // Current/live longitude.
    required double currentLongitude,
  }) async {
    // Purana live matching endpoint call karta tha.
    final res = await ApiService.post(
        '/api/tracking/check-region', {
      // Faculty id request body mein.
      'facultyAccountId': facultyAccountId,
      // Latitude request body mein.
      'currentLatitude':  currentLatitude,
      // Longitude request body mein.
      'currentLongitude': currentLongitude,
    });
    // Response map return karta tha.
    return res as Map<String, dynamic>;
  }
  */
  // ─────────────────────────────────────────────────────────────
  // YAHAN PAR LIVE LOCATION TRACKING KA PURANA CODE KHATAM HOTA HAI
  // ─────────────────────────────────────────────────────────────

  // Faculty ka saved task nikalo
  static Future<List<dynamic>> getFacultyTask(
      int facultyId) async {
    final res = await ApiService.get(
        '/api/tracking/faculty-task/$facultyId');
    return res as List<dynamic>;
  }
}