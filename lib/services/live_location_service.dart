import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'geofence_tracking_service.dart';

class LiveLocationService {
  static Timer? _timer;
  static bool _isTracking = false;

  // Callback jab koi task trigger ho
  static Function(List<dynamic> triggeredTasks)? onTaskTriggered;

  static bool get isTracking => _isTracking;

  // Location permission maango
  static Future<bool> requestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false; // Phone ki GPS band hai
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false; // User ne hamesha ke liye deny kiya
    }

    return true;
  }

  // Live tracking shuru karo — har 15 second location check karega
  static Future<void> startTracking({
    required int facultyAccountId,
  }) async {
    if (_isTracking) return; // Already chal raha hai

    final hasPermission = await requestPermission();
    if (!hasPermission) {
      throw Exception('Location permission denied');
    }

    _isTracking = true;

    // Turant ek baar check karo
    await _checkOnce(facultyAccountId);

    // Phir har 15 second mein check karo
    _timer = Timer.periodic(const Duration(seconds: 15), (timer) {
      _checkOnce(facultyAccountId);
    });
  }

  static Future<void> _checkOnce(int facultyAccountId) async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final result = await GeofenceTrackingService.checkRegion(
        facultyAccountId: facultyAccountId,
        currentLatitude:  position.latitude,
        currentLongitude: position.longitude,
      );

      final bool triggered = result['triggered'] == true;
      if (triggered && onTaskTriggered != null) {
        final tasks = result['tasks'] as List<dynamic>;
        onTaskTriggered!(tasks);
      }
    } catch (e) {
      // Location fail hui to silently skip karo, next cycle try karega
    }
  }

  // Tracking band karo
  static void stopTracking() {
    _timer?.cancel();
    _timer = null;
    _isTracking = false;
  }
}