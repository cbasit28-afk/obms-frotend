import 'package:flutter/material.dart';
import 'constants/app_colors.dart';
import 'screens/auth/login_screen.dart';

void main() {
  runApp(const OBMSApp());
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