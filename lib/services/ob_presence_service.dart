import 'dart:math' as math;

import 'api_service.dart';

// Office Boy building-presence (Live/Demo location + exit alerts) ke API
// wrappers. Backend in-memory state rakhta hai, is liye koi schema change
// nahi hui.
class ObPresenceService {
  // University/building ka fixed center (teacher geofence flow jaisa hi).
  static const double campusLat = 33.6432802348074;
  static const double campusLng = 73.07899793114673;

  // Building boundary radius (meters).
  // University center se 100 meter tak Inside mana jata hai.
  static const double boundaryRadiusMeters = 100;

  // Jis destination par Office Boy jata hai uske around quick task radius.
  static const double destinationRadiusMeters = 50;

  // Do coordinates ke beech ka faasla (Haversine) - map par live preview
  // ke liye, taake submit se pehle hi inside/outside pata chale.
  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadius = 6371000.0;
    double toRad(double deg) => deg * math.pi / 180.0;

    final dLat = toRad(lat2 - lat1);
    final dLng = toRad(lng2 - lng1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(toRad(lat1)) *
            math.cos(toRad(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  // Campus boundary ke andar hai ya bahar?
  static bool isInsideCampus(double latitude, double longitude) {
    return distanceMeters(latitude, longitude, campusLat, campusLng) <=
        boundaryRadiusMeters;
  }

  // POST /api/tracking/ob-location
  // mode: "Live" ya "Demo".
  static Future<Map<String, dynamic>> reportLocation({
    required int officeBoyAccountId,
    required double latitude,
    required double longitude,
    required String mode,
    String? destinationName,
  }) async {
    final res = await ApiService.post('/api/tracking/ob-location', {
      'officeBoyAccountId': officeBoyAccountId,
      'latitude': latitude,
      'longitude': longitude,
      'mode': mode,
      'destinationName': destinationName,
    });
    return res as Map<String, dynamic>;
  }

  // GET /api/tracking/ob-location/{officeBoyId}
  static Future<Map<String, dynamic>> getLocation(int officeBoyId) async {
    final res = await ApiService.get('/api/tracking/ob-location/$officeBoyId');
    return res as Map<String, dynamic>;
  }

  // GET /api/tracking/ob-exit-alerts/{facultyId}
  // Sirf usi floor ke office boys ke exit alerts aate hain.
  static Future<List<dynamic>> getExitAlerts(int facultyId) async {
    final res =
        await ApiService.get('/api/tracking/ob-exit-alerts/$facultyId');
    final map = res as Map<String, dynamic>;
    return (map['alerts'] as List<dynamic>?) ?? <dynamic>[];
  }
}
