import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../services/supervisor_service.dart';
import '../../constants/app_strings.dart';

class ViewFacultyScreen extends StatefulWidget {
  const ViewFacultyScreen({super.key});

  @override
  State<ViewFacultyScreen> createState() => _ViewFacultyScreenState();
}

class _ViewFacultyScreenState extends State<ViewFacultyScreen> {
  List<dynamic> _faculty = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFaculty();
  }

  Future<void> _loadFaculty() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      final data = await SupervisorService.getFaculty();
      setState(() {
        _faculty = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // Generate initials from name e.g. "Dr. Ahmed Khan" → "AK"
  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    // Skip titles like Dr. Prof. Mr. Ms.
    final filtered = parts.where((p) =>
      !['dr.', 'prof.', 'mr.', 'ms.', 'mrs.'].contains(p.toLowerCase())
    ).toList();
    if (filtered.isEmpty) return name[0].toUpperCase();
    if (filtered.length == 1) return filtered[0][0].toUpperCase();
    return (filtered[0][0] + filtered[1][0]).toUpperCase();
  }

  // Naya helper method jo photo check karega
  Widget _buildAvatar(Map<String, dynamic> faculty, int index) {
    final String? imagePath = faculty['imagePath'] as String?;
    
    return Container(
      width: 48,
      height: 48,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _avatarColor(index),
        borderRadius: BorderRadius.circular(14),
      ),
      child: (imagePath != null && imagePath.isNotEmpty)
          ? Image.network(
              '${AppStrings.baseUrl}$imagePath',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(
                child: Text(
                  _initials(faculty['name']),
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            )
          : Center(
              child: Text(
                _initials(faculty['name']),
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
    );
  }

  // Assign a consistent color per faculty card
  Color _avatarColor(int index) {
    final colors = [
      const Color(0xFF0C7347),
      const Color(0xFF1565C0),
      const Color(0xFF6A1B9A),
      const Color(0xFFAD1457),
      const Color(0xFF00695C),
      const Color(0xFF4E342E),
    ];
    return colors[index % colors.length];
  }

  String _floorLabel(int floorNumber) {
    if (floorNumber == 0) return 'Ground Floor';
    if (floorNumber == 1) return 'First Floor';
    if (floorNumber == 2) return 'Second Floor';
    if (floorNumber == 3) return 'Third Floor';
    if (floorNumber == 4) return 'Fourth Floor';
    return 'Floor $floorNumber';
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _loadFaculty,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                          itemCount: _faculty.length,
                          itemBuilder: (context, index) {
                            return _buildFacultyCard(index);
                          },
                        ),
                      ),
          ),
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
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'View Faculty',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.school_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFacultyCard(int index) {

    print("Faculty Data => ${_faculty[index]}");  // yeh main print kr rha ho yaha sy khatam krna hai 
    final faculty = _faculty[index];
    final name = faculty['name'] as String;
    final office = faculty['office'] as String? ?? 'N/A';
 
 
 // ✅ FIX: floor directly string use karo, int conversion hata do
  final String floorName = faculty['floor']?.toString() ?? 'N/A';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
             // Avatar
          _buildAvatar(faculty, index),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  office,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.layers_outlined,
                      size: 13,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      floorName,// _floorLabel(floor),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 60, color: AppColors.textGrey),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textGrey, fontSize: 14),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadFaculty,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text('Retry', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}