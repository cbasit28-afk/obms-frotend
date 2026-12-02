import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../supervisor/supervisor_dashboard.dart';
import '../faculty/faculty_dashboard.dart';
import '../officeboy/ob_dashboard.dart';
import 'dart:convert'; // List save karne ke liye
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/profile_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String _selectedRole = "Supervisor"; // "Supervisor", "Faculty", "Office Boy"
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  List<Map<String, String>> _savedUsers = []; // 👈 Naya variable


  // Role mapping
  final Map<String, int> _roleMap = {
    "Supervisor": 3,
    "Faculty": 2,
    "Office Boy": 1,
  };


   @override
  void initState() {
    super.initState();
    _loadSavedUsers();
  }

    Future<void> _loadSavedUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final String? usersJson = prefs.getString('saved_users_list');
    
    if (usersJson != null) {
      final List<dynamic> decoded = jsonDecode(usersJson);
      setState(() {
        _savedUsers = decoded.map((e) => Map<String, String>.from(e)).toList();
      });
    }
  }


  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _selectRole(String role) {
    setState(() {
      _selectedRole = role;
      _errorMessage = null;
    });
  }

  Future<void> _login() async {
    final name = _nameController.text.trim();
    final password = _passwordController.text.trim();

    if (name.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Please enter name and password');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Get role value from selected role string
      final int selectedRoleValue = _roleMap[_selectedRole] ?? 3;
      
      final UserModel user = await AuthService.login(name, password);

      // Role mismatch check
      if (user.role != selectedRoleValue) {
        setState(() {
          _errorMessage = 'Selected role does not match your account';
          _isLoading = false;
        });
        return;
      }


        await _saveUserToSuggestions(name, password, _selectedRole);

     // await AuthService.saveUser(user);

      if (!mounted) return;

      // ✅ Login response mein photo nahi aati, isliye profile se imagePath
      //    alag se fetch karke user mein daalte hain. Fail ho to login nahi rukta.
      UserModel finalUser = user;
      try {
        final profile = await ProfileService.getProfile(user.id);
        final String? img = profile['imagePath'] as String?;
        if (img != null && img.isNotEmpty) {
          finalUser = user.copyWith(imagePath: img);
        }
      } catch (_) {
        // photo na mile to initials hi dikhenge
      }
      if (!mounted) return;
      // Navigate based on role
      if (user.role == 3) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => SupervisorDashboard(user: finalUser),
          ),
        );
      } else if (user.role == 2) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => FacultyDashboard(user: finalUser),
          ),
        );
      } else if (user.role == 1) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ObDashboard(user: finalUser),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // ========== TOP SECTION (Greenish Background) ==========
          Container(
            height: MediaQuery.of(context).size.height * 0.4,
            color: const Color(0xFFE9F6ED), // Light green background
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo with rounded corners
                   ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/BiitLogo.jpg',
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "BIIT Office Boy",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D5A3B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Management System",
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ========== BOTTOM SECTION (White Background) ==========
          Expanded(
            child: Container(
              color: Colors.white,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 30),

                    // Welcome Back
                    const Text(
                      "Welcome Back",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D5A3B),
                      ),
                    ),

                    const SizedBox(height: 25),

                    // Username Field with Smart Suggestions
                    Autocomplete<Map<String, String>>(
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty) {
                          return _savedUsers;
                        }
                        return _savedUsers.where((user) {
                          return user['name']!
                              .toLowerCase()
                              .contains(textEditingValue.text.toLowerCase());
                        });
                      },
                      displayStringForOption: (user) => user['name']!,
                      onSelected: (Map<String, String> selectedUser) {
                        setState(() {
                          _nameController.text = selectedUser['name']!;
                          _passwordController.text = selectedUser['password'] ?? '';
                          
                          final savedRole = selectedUser['role'];
                          if (savedRole != null && _roleMap.containsKey(savedRole)) {
                            _selectedRole = savedRole;
                          }
                        });
                      },
                      fieldViewBuilder: (
                        BuildContext context,
                        TextEditingController fieldController,
                        FocusNode fieldFocusNode,
                        VoidCallback onFieldSubmitted,
                      ) {
                        if (fieldController.text.isEmpty && _nameController.text.isNotEmpty) {
                          fieldController.text = _nameController.text;
                          fieldController.selection = TextSelection.fromPosition(
                            TextPosition(offset: fieldController.text.length),
                          );
                        }
                        
                        fieldController.addListener(() {
                          if (_nameController.text != fieldController.text) {
                            _nameController.text = fieldController.text;
                          }
                        });

                        return TextField(
                          controller: fieldController,
                          focusNode: fieldFocusNode,
                          onSubmitted: (_) => onFieldSubmitted(),
                          decoration: InputDecoration(
                            labelText: "Username",
                            labelStyle: const TextStyle(color: Colors.grey),
                            prefixIcon: const Icon(Icons.person, color: Colors.grey),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFF2D5A3B), width: 1.5),
                            ),
                          ),
                        );
                      },
                      optionsViewBuilder: (context, onSelected, options) {
                        return Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 4,
                            borderRadius: BorderRadius.circular(12),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 200, maxWidth: 320),
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                itemCount: options.length,
                                itemBuilder: (context, index) {
                                  final user = options.elementAt(index);
                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: const Color(0xFFE9F6ED),
                                      child: Text(
                                        (user['name'] ?? 'U').substring(0, 1).toUpperCase(),
                                        style: const TextStyle(
                                          color: Color(0xFF2D5A3B),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    title: Text(user['name'] ?? ''),
                                    subtitle: Text(user['role'] ?? ''),
                                    onTap: () => onSelected(user),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 15),

                    // Password Field
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: "Password",
                        labelStyle: const TextStyle(color: Colors.grey),
                        prefixIcon: const Icon(Icons.lock, color: Colors.grey),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF2D5A3B), width: 1.5),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Select Role Label
                    const Text(
                      "Select Role",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Role Selection Buttons (Pill-shaped)
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _roleButton("Supervisor"),
                          _roleButton("Faculty"),
                          _roleButton("Office Boy"),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Error Message
                    if (_errorMessage != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.red.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ),

                    if (_errorMessage != null) const SizedBox(height: 16),

                    // Login Button (Gradient)
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          elevation: 5,
                          shadowColor: const Color(0xFF2D5A3B).withOpacity(0.3),
                        ),
                        child: Ink(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF116B43), // Light green
                                Color(0xFF0A5537), // Dark green
                              ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                          ),
                          child: Container(
                            alignment: Alignment.center,
                            height: 55,
                            child: _isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text(
                                    "Login",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Role button widget (pill-shaped)
  Widget _roleButton(String role) {
    final bool isSelected = _selectedRole == role;

    return Expanded(
      child: GestureDetector(
        onTap: () => _selectRole(role),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
            border: isSelected
                ? Border.all(color: Colors.grey.shade400, width: 1.5)
                : Border.all(color: Colors.transparent),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      spreadRadius: 1,
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              role,
              style: TextStyle(
                color: isSelected ? const Color(0xFF116B43) : Colors.black87,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }


    Future<void> _saveUserToSuggestions(String name, String password, String role) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Naya user object
    final Map<String, String> newUser = {
      'name': name,
      'password': password,
      'role': role,
    };

    // Purani list se agar yeh user pehle se hai toh usko hatao
    _savedUsers.removeWhere((u) => u['name']?.toLowerCase() == name.toLowerCase());
    
    // Naya user list ke shuru mein add karo (latest first)
    _savedUsers.insert(0, newUser);
    
    // Max 5 users save karo taake list bohot lambi na ho
    if (_savedUsers.length > 5) {
      _savedUsers = _savedUsers.sublist(0, 5);
    }

    // Save to SharedPreferences
    await prefs.setString('saved_users_list', jsonEncode(_savedUsers));
  }
}