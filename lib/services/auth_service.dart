import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import 'api_service.dart';

class AuthService {
  static const String _userKey = 'logged_in_user';

  // Login API call
  static Future<UserModel> login(String name, String password) async {
    final response = await ApiService.post('/api/Auth/login', {
      'name':     name,
      'password': password,
    });
    return UserModel.fromJson(response);
  }

  // // Save user to local storage after login
  // static Future<void> saveUser(UserModel user) async {
  //   final prefs = await SharedPreferences.getInstance();
  //   await prefs.setString(_userKey, jsonEncode(user.toJson()));
  // }

  // Get saved user (to stay logged in)
  static Future<UserModel?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_userKey);
    if (data == null) return null;
    return UserModel.fromJson(jsonDecode(data));
  }

  // Logout — clear saved user
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }
}