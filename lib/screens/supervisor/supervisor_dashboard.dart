import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../screens/auth/login_screen.dart';
import '../../services/supervisor_service.dart';
import 'view_floors_screen.dart';
import 'view_officeboys_screen.dart';
import 'view_faculty_screen.dart';
import 'view_feedback_screen.dart';
import 'supervisor_review_screen.dart';
import 'supervisor_pending_leaves_screen.dart';
import '../../services/leave_service.dart';
import '../profile/profile_screen.dart';
import '../../constants/app_strings.dart';


class SupervisorDashboard extends StatefulWidget {
  final UserModel user;
  const SupervisorDashboard({super.key, required this.user});

  @override
  State<SupervisorDashboard> createState() => _SupervisorDashboardState();
}

class _SupervisorDashboardState extends State<SupervisorDashboard> {
  Map<String, dynamic>? _dashboardData;
  bool _isLoading = true;
  String? _error;
  int _pendingLeaveCount = 0;
   late UserModel _currentUser;


  @override
  void initState() {
    super.initState();
       _currentUser = widget.user;
    _loadDashboard();
     _loadPendingLeaveCount();
  }

  Future<void> _loadDashboard() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      final data = await SupervisorService.getDashboard();
      setState(() {
        _dashboardData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }
  Future<void> _loadPendingLeaveCount() async {
    try {
      final leaves = await LeaveService.getPendingLeaves();
      if (mounted) {
        setState(() => _pendingLeaveCount = leaves.length);
      }
    } catch (e) {
      // silently fail
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Logout',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textGrey),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Logout',
              style: TextStyle(color: AppColors.white),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadDashboard,
        child: CustomScrollView(
          slivers: [
            // Green curved header
            SliverToBoxAdapter(child: _buildHeader()),

            if (_isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(child: _buildError())
            else ...[
              // Stat cards
              SliverToBoxAdapter(child: _buildStatCards()),
              // Quick actions
              SliverToBoxAdapter(child: _buildQuickActions()),
              const SliverToBoxAdapter(child: SizedBox(height: 30)),
            ],
          ],
        ),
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
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Supervisor Dashboard',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Welcome, ${widget.user.name}',
                  style: TextStyle(
                    color: AppColors.white.withOpacity(0.85),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Manage your system',
                  style: TextStyle(
                    color: AppColors.white.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // ✅ Avatar (tap karo → Profile screen)
          GestureDetector(
            onTap: () async {
              // Profile screen kholo aur wapas aane par image receive karo
              final String? newImagePath = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(
                    userId: _currentUser.id,
                    userName: _currentUser.name,
                  ),
                ),
              );
              
              // Agar photo change hui hai, toh dashboard update karo
              if (newImagePath != null && mounted) {
                setState(() {
                  _currentUser = _currentUser.copyWith(imagePath: newImagePath);
                });
              }
            },
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias, // Photo ko gol rakhne ke liye
              child: (_currentUser.imagePath != null && _currentUser.imagePath!.isNotEmpty)
                  ? Image.network(
                      '${AppStrings.baseUrl}${_currentUser.imagePath}',
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          _initials(_currentUser.name),
                          style: const TextStyle(color: AppColors.white, fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        _initials(_currentUser.name),
                        style: const TextStyle(color: AppColors.white, fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),

          // ✅ Logout button (yeh wapas add kiya)
          GestureDetector(
            onTap: _logout,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: AppColors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildStatCards() {
    final data = _dashboardData!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Calculate card height based on available width
          final cardWidth = (constraints.maxWidth - 14) / 2; // 14 is crossAxisSpacing
          final cardHeight = cardWidth * 0.85; // Make height proportional to width
          
          return GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: cardWidth / cardHeight, // Dynamic aspect ratio
            children: [
              _statCard(
                icon: Icons.layers_outlined,
                count: '${data['totalFloors'] ?? 0}',
                label: 'Total Floors',
              ),
              _statCard(
                icon: Icons.meeting_room_outlined,
                count: '${data['totalOffices'] ?? 0}',
                label: 'Total Offices',
              ),
              _statCard(
                icon: Icons.school_outlined,
                count: '${data['totalFaculty'] ?? 0}',
                label: 'Total Faculty',
              ),
              _statCard(
                icon: Icons.people_outline,
                count: '${data['totalOfficeBoys'] ?? 0}',
                label: 'Office Boys',
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String count,
    required String label,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                count,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textGrey,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    final data = _dashboardData!;
    final int obCount = (data['officeboys'] as List?)?.length ?? 0;
    final int facultyCount = (data['faculty'] as List?)?.length ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 14),
          _actionTile(
            icon: Icons.layers_outlined,
            label: 'View Floors & Offices',
            badge: null,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ViewFloorsScreen()),
            ),
          ),
          _actionTile(
            icon: Icons.school_outlined,
            label: 'View Faculty',
            badge: '$facultyCount',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ViewFacultyScreen()),
            ),
          ),
          _actionTile(
            icon: Icons.people_outline,
            label: 'View Office Boys',
            badge: '$obCount Available',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ViewOfficeBoysScreen()),
            ),
          ),
          _actionTile(
            icon: Icons.star_outline_rounded,
            label: 'Office Boy Reviews',
            badge: null,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SupervisorReviewScreen(),
              ),
            ),
          ),
          _actionTile(
            icon: Icons.chat_bubble_outline,
            label: 'Faculty Feedback',
            badge: null,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ViewFeedbackScreen()),
            ),
          ),
                    _actionTile(
            icon: Icons.calendar_today_outlined,
            label: 'Leave Requests',
            badge: _pendingLeaveCount > 0
                ? '$_pendingLeaveCount Pending'
                : null,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SupervisorPendingLeavesScreen(),
                ),
              );
              _loadPendingLeaveCount(); // wapas aake refresh
            },
          ),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String label,
    required String? badge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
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
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.primary, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 4),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 6),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: AppColors.textGrey,
            ),
          ],
        ),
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
              onPressed: _loadDashboard,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.white),
              label: const Text(
                'Retry',
                style: TextStyle(color: AppColors.white),
              ),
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






/*
          _actionTile(
            icon: Icons.event_busy_outlined,
            label: 'Pending Leaves',
            badge: _pendingLeaveCount > 0 ? '$_pendingLeaveCount Pending' : null,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SupervisorPendingLeavesScreen(),
                ),
              );
              _loadPendingLeaveCount(); // wapas aake refresh
            },
          ),
*/