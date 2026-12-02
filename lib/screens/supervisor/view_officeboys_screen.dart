import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../services/supervisor_service.dart';
import '../../constants/app_strings.dart';

class ViewOfficeBoysScreen extends StatefulWidget {
  const ViewOfficeBoysScreen({super.key});

  @override
  State<ViewOfficeBoysScreen> createState() => _ViewOfficeBoysScreenState();
}

class _ViewOfficeBoysScreenState extends State<ViewOfficeBoysScreen> {
  List<dynamic> _officeBoys = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOfficeBoys();
  }

  Future<void> _loadOfficeBoys() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      final data = await SupervisorService.getOfficeBoys();
      setState(() {
        _officeBoys = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
    // Naya helper method jo photo check karega
  Widget _buildAvatar(Map<String, dynamic> ob, int index) {
    final String? obImage = ob['imagePath'] as String?;
    
    return Container(
      width: 48,
      height: 48,
      clipBehavior: Clip.antiAlias, // Image ko box ke andar rakhne ke liye
      decoration: BoxDecoration(
        color: _avatarColor(index),
        borderRadius: BorderRadius.circular(14),
      ),
      child: (obImage != null && obImage.isNotEmpty)
          ? Image.network(
              '${AppStrings.baseUrl}$obImage', // AppStrings import karna hoga
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(
                child: Text(
                  _initials(ob['name']),
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            )
          : Center(
              child: Text(
                _initials(ob['name']),
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
    );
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

  String _floorLabel(dynamic floors) {
    if (floors == null) return 'N/A';
    if (floors is List && floors.isNotEmpty) {
      final f = floors[0];
      if (f == 0) return 'Ground Floor';
      if (f == 1) return 'First Floor';
      if (f == 2) return 'Second Floor';
      if (f == 3) return 'Third Floor';
      if (f == 4) return 'Fourth Floor';
      return 'Floor $f';
    }
    return 'N/A';
  }

  @override
  Widget build(BuildContext context) {
    // Count available (no current pending task — shown as available)
    final availableCount = _officeBoys.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: Column(
        children: [
          _buildHeader(availableCount),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _loadOfficeBoys,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                          itemCount: _officeBoys.length,
                          itemBuilder: (context, index) {
                            return _buildObCard(index);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(int count) {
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'View Office Boys',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$count Available',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 12,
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
            child: Image.asset(
                      'assets/images/BiitLogo.jpg',
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildObCard(int index) {
    final ob = _officeBoys[index];
    final name = ob['name'] as String;
    final assignedOffices = ob['assignedOffices'] as List<dynamic>? ?? [];
    final assignedFloors = ob['assignedFloors'];
    final floorLabel = _floorLabel(assignedFloors);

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
                    // Avatar
          _buildAvatar(ob, index),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name + Available badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Available',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Floor
                Row(
                  children: [
                    const Icon(
                      Icons.layers_outlined,
                      size: 13,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      floorLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Assigned offices
                if (assignedOffices.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.meeting_room_outlined,
                        size: 13,
                        color: AppColors.textGrey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          assignedOffices.join(', '),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textGrey,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
            const Icon(
              Icons.wifi_off_rounded,
              size: 60,
              color: AppColors.textGrey,
            ),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textGrey, fontSize: 14),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadOfficeBoys,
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