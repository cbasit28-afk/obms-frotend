import 'package:flutter/material.dart';

// Dummy Colors (Taky errors na ayein agar constants missing hon)
class AppColors {
  static const primary = Color(0xFF0C7347);
  static const primaryLight = Color(0xFFE8F5E9);
  static const textDark = Color(0xFF1A1A1A);
  static const textGrey = Color(0xFF757575);
  static const white = Colors.white;
  static const border = Color(0xFFEEEEEE);
}

// Simple Dummy Model
class UserModel {
  final String id;
  final String name;
  UserModel({required this.id, required this.name});
}

class FacultyDashboard extends StatefulWidget {
  final UserModel user;
  const FacultyDashboard({super.key, required this.user});

  @override
  State<FacultyDashboard> createState() => _FacultyDashboardState();
}

class _FacultyDashboardState extends State<FacultyDashboard> {
  // Static Dummy Data for UI testing
  final List<Map<String, dynamic>> _officeBoys = [
    {
      'name': 'Ahmed Ali',
      'floor': 1,
      'assignedOffices': ['Room 101', 'Room 105'],
    },
    {
      'name': 'Sajid Khan',
      'floor': 2,
      'assignedOffices': ['Lab A', 'Staff Room'],
    },
    {
      'name': 'Zohaib Hassan',
      'floor': 0,
      'assignedOffices': ['Reception'],
    },
  ];

  bool _isLoading = false; // Loading khatam kr di
  String? _error; // Error null kr dia

  // Initials logic (retained for UI)
  String _initials(String name) {
    final parts = name.trim().split(' ');
    final filtered = parts
        .where((p) => !['dr.', 'prof.', 'mr.', 'ms.', 'mrs.']
            .contains(p.toLowerCase()))
        .toList();
    if (filtered.isEmpty) return name[0].toUpperCase();
    if (filtered.length == 1) return filtered[0][0].toUpperCase();
    return (filtered[0][0] + filtered[1][0]).toUpperCase();
  }

  Color _avatarColor(int index) {
    final colors = [
      const Color(0xFF0C7347),
      const Color(0xFF1565C0),
      const Color(0xFF6A1B9A),
      const Color(0xFFAD1457),
      const Color(0xFF00695C),
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeader()),
          SliverToBoxAdapter(child: _buildOfficeBoysList()),
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                _initials(widget.user.name),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.user.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => print("Logout Tapped"),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfficeBoysList() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Assigned Office Boys',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              GestureDetector(
                onTap: () => print("Refresh Tapped"),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(
            _officeBoys.length,
            (index) => _buildObCard(index),
          ),
        ],
      ),
    );
  }

  Widget _buildObCard(int index) {
    final ob = _officeBoys[index];
    final name = ob['name'] as String;
    final floor = ob['floor'] as int? ?? 0;
    final assignedOffices = ob['assignedOffices'] as List<String>;

    String floorLabel = floor == 0 ? 'Ground Floor' : 'Floor $floor';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _avatarColor(index),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      _initials(name),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '+92 300 0000000',
                        style: TextStyle(fontSize: 12, color: AppColors.textGrey),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Available',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(floorLabel,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textGrey)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 10),
            Text(
              "Rooms: ${assignedOffices.join(', ')}",
              style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => print("Assign Task for $name"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Assign Task'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}