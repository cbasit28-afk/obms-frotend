// ═════════════════════════════════════════════════════════════════
// YAHAN SE LIVE LOCATION TRACKING KA PURANA CODE SHURU HOTA HAI
// (Automatic GPS polling + timer based matching. Manual "Set Location"
//  flow use hone ki wajah se yeh service comment kar di gayi hai.
//  Delete nahi kiya, sirf reference ke liye mehfooz hai.)
// ═════════════════════════════════════════════════════════════════
/*
import 'dart:async'; // Timer class import — periodic GPS polling ke liye.
import 'package:geolocator/geolocator.dart'; // GPS permission + current position ke liye.
import 'geofence_tracking_service.dart'; // Live region-check API helper import.

// Live location tracking ka singleton-style service class.
class LiveLocationService {
  // Timer jo har 15 second GPS check chalata tha.
  static Timer? _timer;
  // Tracking currently ON hai ya OFF — state flag.
  static bool _isTracking = false;

  // Callback jab koi geofence task trigger hota tha (dashboard snackbar ke liye).
  static Function(List<dynamic> triggeredTasks)? onTaskTriggered;

  // Bahar se check karne ke liye getter — tracking chal rahi hai ya nahi.
  static bool get isTracking => _isTracking;

  // Location permission maango
  static Future<bool> requestPermission() async {
    // Phone ki GPS service enabled hai ya nahi check karta tha.
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    // Agar GPS band hai to false return karta tha.
    if (!serviceEnabled) {
      // GPS off — permission nahi mil sakti.
      return false;
    }

    // App ki current location permission check karta tha.
    LocationPermission permission = await Geolocator.checkPermission();
    // Agar permission denied hai to user se dobara maangta tha.
    if (permission == LocationPermission.denied) {
      // System permission dialog show karta tha.
      permission = await Geolocator.requestPermission();
      // User ne phir deny kiya to false.
      if (permission == LocationPermission.denied) {
        // Permission nahi mili.
        return false;
      }
    }

    // Agar user ne hamesha ke liye deny kiya hai to false.
    if (permission == LocationPermission.deniedForever) {
      // Settings se manually allow karna padega.
      return false;
    }

    // Permission mil gayi.
    return true;
  }

  // Live tracking shuru karo — har 15 second location check karega
  static Future<void> startTracking({
    // Kis faculty ke tasks track karne hain.
    required int facultyAccountId,
  }) async {
    // Agar pehle se tracking chal rahi hai to duplicate timer na banaye.
    if (_isTracking) return;

    // Pehle location permission hasil karta tha.
    final hasPermission = await requestPermission();
    // Permission na milne par exception throw karta tha.
    if (!hasPermission) {
      // Caller ko signal ke permission denied hai.
      throw Exception('Location permission denied');
    }

    // Tracking ON mark karta tha.
    _isTracking = true;

    // Turant ek baar check karo
    await _checkOnce(facultyAccountId);

    // Phir har 15 second mein check karo
    _timer = Timer.periodic(const Duration(seconds: 15), (timer) {
      // Har cycle par current GPS se geofence match chalata tha.
      _checkOnce(facultyAccountId);
    });
  }

  // Ek dafa current GPS nikaal kar backend check-region call karta tha.
  static Future<void> _checkOnce(int facultyAccountId) async {
    try {
      // Device ki current high-accuracy location leta tha.
      final position = await Geolocator.getCurrentPosition(
        // GPS accuracy level.
        desiredAccuracy: LocationAccuracy.high,
      );

      // Backend ko live coordinates bhejkar matching karwata tha.
      final result = await GeofenceTrackingService.checkRegion(
        // Faculty id pass karta tha.
        facultyAccountId: facultyAccountId,
        // Live latitude pass karta tha.
        currentLatitude:  position.latitude,
        // Live longitude pass karta tha.
        currentLongitude: position.longitude,
      );

      // Backend response se trigger flag nikaalta tha.
      final bool triggered = result['triggered'] == true;
      // Agar kuch trigger hua aur callback set hai to callback call karta tha.
      if (triggered && onTaskTriggered != null) {
        // Response se triggered tasks ki list nikaalta tha.
        final tasks = result['tasks'] as List<dynamic>;
        // Dashboard ko notify karta tha.
        onTaskTriggered!(tasks);
      }
    } catch (e) {
      // Location fail hui to silently skip karo, next cycle try karega
    }
  }

  // Tracking band karo
  static void stopTracking() {
    // Periodic timer cancel karta tha.
    _timer?.cancel();
    // Timer reference null karta tha.
    _timer = null;
    // Tracking state OFF karta tha.
    _isTracking = false;
  }
}
*/
// ═════════════════════════════════════════════════════════════════
// YAHAN PAR LIVE LOCATION TRACKING KA PURANA CODE KHATAM HOTA HAI
// ═════════════════════════════════════════════════════════════════
