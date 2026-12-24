import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
// Android Maps implementation — hybrid composition mode force karne ke liye.
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'constants/app_colors.dart';
import 'screens/auth/login_screen.dart';

void main() {
  _configureAndroidMapsRendering();
  runApp(const OBMSApp());
}

// ─────────────────────────────────────────────────────────────────────
// ANDROID MAP CRASH FIX
// Flutter 3.38 ka default Android platform-view path (Texture Layer
// Hybrid Composition) Android 13 se neeche "ImageReaderSurfaceProducer"
// use karta hai. Jab GoogleMap create/dispose hota hai ya resize hota
// hai to raster thread par yeh exception aati hai:
//   java.lang.IllegalStateException: Image is already closed
//     at android.media.ImageReader$SurfaceImage.getHardwareBuffer(...)
// aur engine process abort kar deta hai:
//   Check failed: fml::jni::CheckException(env)
//   Fatal signal 6 (SIGABRT) ... name: 2.raster
// Isi liye app "Lost connection to device" ke saath band ho jati thi.
//
// Google Maps ko Hybrid Composition (AndroidView) mode par force karne
// se yeh ImageReader texture path use hi nahi hota, is liye crash nahi
// aata. Map functional rahega (thoda kam performant, lekin stable).
// ─────────────────────────────────────────────────────────────────────
void _configureAndroidMapsRendering() {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

  final GoogleMapsFlutterPlatform mapsImplementation =
      GoogleMapsFlutterPlatform.instance;
  if (mapsImplementation is GoogleMapsFlutterAndroid) {
    mapsImplementation.useAndroidViewSurface = true;
  }
}

class OBMSApp extends StatelessWidget {
  const OBMSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BIIT OB Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: AppColors.primary,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFFF0F7F4),
        useMaterial3: true,
      ),
      home: const LoginScreen(), // ✅ seedha login screen
    );
  }
}