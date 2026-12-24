import 'package:flutter/material.dart';
import 'dart:async';
import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/faculty_service.dart';
import '../auth/login_screen.dart';
import 'assign_task_screen.dart';
import 'quick_task_add_screen.dart';
import 'view_tasks_screen.dart';
// Purana live tracking service import — manual "Set Location" flow use hota hai.
// (Live location tracking ka pura code comment kar diya gaya hai.)
// import '../../services/live_location_service.dart';
// Office Boy exit alerts (same-floor faculty notifications).
import '../../services/ob_presence_service.dart';
// Purani "Set Location Task" screen — naye manual flow ne replace kar diya hai.
// import 'arrival_departure_screen.dart';
import 'faculty_set_location_screen.dart';
import '../profile/profile_screen.dart';
import '../../constants/app_strings.dart';


class FacultyDashboard extends StatefulWidget {
  final UserModel user;
  const FacultyDashboard({super.key, required this.user});

  @override
  State<FacultyDashboard> createState() => _FacultyDashboardState();
}

class _FacultyDashboardState extends State<FacultyDashboard> {
  List<dynamic> _officeBoys = [];
  bool _isLoading = true;

  // Office Boy exit alerts (sirf isi floor ke Office Boys ke).
  List<dynamic> _exitAlerts = [];
  // Jin cycles par faculty ne "Add Task" kar diya ya dismiss kar diya -
  // dobara wahi alert nahi dikhta. Naye exit cycle par naya alert aata hai.
  final Set<String> _dismissedCycles = {};
  // YAHAN SE LIVE LOCATION TRACKING KA PURANA FRONTEND CODE SHURU HOTA HAI
  // bool _isTrackingOn = false; // Live tracking ON hone par header mein green dot dikhata tha.
  // YAHAN PAR LIVE LOCATION TRACKING KA PURANA FRONTEND CODE KHATAM HOTA HAI
  late UserModel _currentUser; // photo update ke liye
  String? _error;
  Timer? _refreshTimer;
@override
void initState() {
  super.initState();
  _currentUser = widget.user;
  _loadOfficeBoys();
  // _startLiveTracking(); // Purana live GPS tracking automatically start karta tha.

  // Doosre teachers ke task start/complete hone par card auto-update ho.
  _refreshTimer = Timer.periodic(
    const Duration(seconds: 10),
    (_) => _loadOfficeBoys(silent: true),
  );
}

// ─────────────────────────────────────────────────────────────
// YAHAN SE LIVE LOCATION TRACKING KA PURANA FRONTEND CODE SHURU HOTA HAI
// (Automatic GPS + timer based tracking. Manual "Set Location" flow
//  use hota hai, is liye yeh code comment kar diya gaya hai.)
// ─────────────────────────────────────────────────────────────
/*
Future<void> _startLiveTracking() async { // Purana live tracking start method.
  LiveLocationService.onTaskTriggered = (tasks) { // Trigger hone par callback set karta tha.
    if (!mounted) return; // Screen dispose ho chuki ho to kuch na kare.
    ScaffoldMessenger.of(context).showSnackBar( // Trigger notification snackbar dikhata tha.
      SnackBar( // Snackbar widget banata tha.
        content: Text( // Snackbar ka text.
          '${tasks.length} geofence task(s) triggered!', // Kitne tasks trigger hue.
          style: const TextStyle(color: Colors.white), // White text style.
        ), // Text widget band.
        backgroundColor: AppColors.success, // Green success background.
        behavior: SnackBarBehavior.floating, // Floating snackbar style.
        shape: RoundedRectangleBorder( // Rounded corners.
            borderRadius: BorderRadius.circular(12)), // 12px radius.
        margin: const EdgeInsets.all(16), // Screen edges se margin.
      ), // SnackBar band.
    ); // showSnackBar band.
  }; // Callback band.

  try { // Permission/tracking errors ko handle karta tha.
    await LiveLocationService.startTracking( // Periodic GPS tracking start karta tha.
      facultyAccountId: widget.user.id, // Current teacher ki id pass karta tha.
    ); // startTracking band.
    if (mounted) setState(() => _isTrackingOn = true); // Header status ON karta tha.
  } catch (e) { // Permission na mile to error ignore karta tha.
    // Permission na mile to silently ignore, user manually bhi
    // location on kar sakta hai settings se
  } // try-catch band.
} // _startLiveTracking band.
*/
// ─────────────────────────────────────────────────────────────
// YAHAN PAR LIVE LOCATION TRACKING KA PURANA FRONTEND CODE KHATAM HOTA HAI
// ─────────────────────────────────────────────────────────────

@override
void dispose() {
  _refreshTimer?.cancel();
  // LiveLocationService.stopTracking(); // Purana live GPS timer band karta tha.
  super.dispose();
}
  // Exit alerts fail ho jayein to dashboard list phir bhi chale.
  Future<List<dynamic>> _fetchExitAlerts() async {
    try {
      return await ObPresenceService.getExitAlerts(widget.user.id);
    } catch (_) {
      return <dynamic>[];
    }
  }

  Future<void> _loadOfficeBoys({bool silent = false}) async {
    try {
      if (!silent && mounted) {
        setState(() {
          _isLoading = true;
          _error = null;
        });
      }
      final results = await Future.wait([
        FacultyService.getOfficeBoysByFaculty(widget.user.id),
        _fetchExitAlerts(),
      ]);
      if (!mounted) return;
      setState(() {
        _officeBoys = results[0];
        _exitAlerts = results[1];
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      // Silent refresh fail ho to purana data hi dikhao (UI na toote).
      if (silent) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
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

  // ✅ STEP 7: Build method with Location Task button added
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadOfficeBoys,
        child: CustomScrollView(
          slivers: [
            // 1. Header
            SliverToBoxAdapter(child: _buildHeader()),
            
            // ✅ STEP 7: Location Task Button - Added between header and office boys list
            SliverToBoxAdapter(child: _buildLocationTaskButton()),

            // Office Boy exit alerts (same-floor faculty only).
            SliverToBoxAdapter(child: _buildExitAlerts()),

            // 2. Content: loading / error / list
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                child: _buildError(),
              )
            else
              SliverToBoxAdapter(child: _buildOfficeBoysList()),

            // 3. Bottom padding
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // Manual "Set Location" card — teacher ko map screen par le jata hai.
  Widget _buildLocationTaskButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FacultySetLocationScreen(
                user: widget.user,
              ),
            ),
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF0C7347),  // Dark green
                Color(0xFF1A9E62),  // Light green
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Row(
            children: [
              Icon(Icons.location_on_rounded,
                  color: Colors.white, size: 28),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Set Location',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Pick your location on the map to trigger geofence tasks',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white70, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ── Office Boy exit alerts (same-floor isolation) ──
  Widget _buildExitAlerts() {
    final visible = _exitAlerts
        .where((a) => !_dismissedCycles.contains(a['cycleId']))
        .toList();

    if (visible.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(
        children: visible
            .map((alert) => _buildExitAlertCard(alert))
            .toList(),
      ),
    );
  }

  Widget _buildExitAlertCard(dynamic alert) {
    final obName = (alert['officeBoyName'] as String?) ?? 'Office Boy';
    final destination =
        (alert['destinationName'] as String?) ?? 'Outside campus';
    final floors = alert['floors'];
    final floorText = floors is List ? floors.join(', ') : '';
    final isDemo = (alert['mode'] as String?) == 'Demo';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFB74D),
            Color(0xFFF57C00),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.warning.withOpacity(0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.campaign_rounded,
                color: Colors.white,
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$obName is going to $destination. Want to add a task?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  final cycleId = alert['cycleId'] as String?;
                  if (cycleId != null) {
                    setState(() => _dismissedCycles.add(cycleId));
                  }
                },
                child: const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(
                    Icons.close_rounded,
                    color: Colors.white70,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          if (floorText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 36, top: 4),
              child: Text(
                'Your floor: $floorText${isDemo ? '  •  Demo' : ''}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              height: 38,
              child: ElevatedButton.icon(
                onPressed: () => _openQuickAdd(alert),
                icon: const Icon(
                  Icons.add_task_rounded,
                  size: 17,
                  color: AppColors.warning,
                ),
                label: const Text(
                  'Add Task',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.warning,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Alert par "Add Task" - quick add screen kholta hai.
  Future<void> _openQuickAdd(dynamic alert) async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => QuickTaskAddScreen(
          user: widget.user,
          alert: alert,
        ),
      ),
    );

    if (!mounted) return;

    if (added == true) {
      // Isi cycle ka alert dobara na dikhe.
      final cycleId = alert['cycleId'] as String?;
      if (cycleId != null) _dismissedCycles.add(cycleId);
      setState(() {});
      _loadOfficeBoys(silent: true);
    }
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(
                icon: Icons.home_rounded,
                activeIcon: Icons.home_rounded,
                label: 'Dashboard',
                isActive: true,
                onTap: () {},
              ),
              _navItem(
                icon: Icons.assignment_outlined,
                activeIcon: Icons.assignment_rounded,
                label: 'Tasks',
                isActive: false,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ViewTasksScreen(user: widget.user),
                    ),
                  );
                },
              ),
              _navItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person_rounded,
                label: 'Profile',
                isActive: false,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? AppColors.primary : AppColors.textGrey,
              size: 24,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? AppColors.primary : AppColors.textGrey,
              ),
            ),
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
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
      child: Row(
        children: [
          // ✅ Avatar (tap → Profile screen)
          GestureDetector(
            onTap: () async {
              final String? newImagePath = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(
                    userId: _currentUser.id,
                    userName: _currentUser.name,
                  ),
                ),
              );
              if (newImagePath != null && mounted) {
                setState(() => _currentUser =
                    _currentUser.copyWith(imagePath: newImagePath));
              }
            },
            child: Container(
              width: 46,
              height: 46,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: (_currentUser.imagePath != null &&
                      _currentUser.imagePath!.isNotEmpty)
                  ? Image.network(
                      '${AppStrings.baseUrl}${_currentUser.imagePath}',
                      width: 46,
                      height: 46,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          _initials(_currentUser.name),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        _initials(_currentUser.name),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800),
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
                // ─────────────────────────────────────────────────────
                // YAHAN SE LIVE LOCATION TRACKING KA PURANA FRONTEND CODE SHURU
                // ─────────────────────────────────────────────────────
                /*
                if (_isTrackingOn) ...[ // Jab live tracking ON ho tab status dikhata tha.
                  const SizedBox(height: 4), // Naam aur status ke beech gap.
                  Row( // Green dot + text wali row.
                    children: [ // Row ke children.
                      Container( // Chhota green indicator dot.
                        width: 6, height: 6, // Dot ka size.
                        decoration: const BoxDecoration( // Dot ki styling.
                          color: Colors.greenAccent, // Green color = tracking active.
                          shape: BoxShape.circle, // Gol dot.
                        ), // BoxDecoration band.
                      ), // Container band.
                      const SizedBox(width: 5), // Dot aur text ke beech gap.
                      const Text( // "Live tracking active" label.
                        'Live tracking active', // Status text.
                        style: TextStyle( // Text styling.
                          color: Colors.white70, // Halka white color.
                          fontSize: 10, // Chhota font.
                        ), // TextStyle band.
                      ), // Text band.
                    ], // Row children band.
                  ), // Row band.
                ], // if-spread band.
                */
                // ─────────────────────────────────────────────────────
                // YAHAN PAR LIVE LOCATION TRACKING KA PURANA FRONTEND CODE KHATAM
                // ─────────────────────────────────────────────────────
              ],
            ),
          ),
          GestureDetector(
            onTap: _logout,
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
          const Text(
            'Assigned Office Boys',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 16),

          if (_officeBoys.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Column(
                  children: [
                    Icon(
                      Icons.people_outline,
                      size: 56,
                      color: AppColors.textGrey.withOpacity(0.5),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No office boys assigned\nto your floor yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textGrey,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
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
    final String? obImage = ob['imagePath'] as String?; // backend se aani chahiye
    final floor = ob['floor'] as String? ?? 'Ground Floor';
    final assignedOffices = ob['assignedOffices'] as List<dynamic>? ?? [];
    final isBusy = ob['isBusy'] == true ||
        (ob['status'] as String? ?? '').toLowerCase() == 'in progress';
    final currentLocation = (ob['currentLocation'] as String?)?.trim();
    final activeTaskCount = (ob['activeTaskCount'] as num?)?.toInt() ?? 0;
    final isSubstitute = ob['isSubstitute'] == true;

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
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: _avatarColor(index),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: (obImage != null && obImage.isNotEmpty)
                      ? Image.network(
                          '${AppStrings.baseUrl}$obImage',
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text(
                              _initials(name),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            _initials(name),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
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
                        name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.phone_outlined,
                            size: 13,
                            color: AppColors.textGrey,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            '+92 300 0000000',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isBusy
                                  ? const Color(0xFFFFF3E0)
                                  : AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: isBusy
                                        ? AppColors.statusPending
                                        : AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isBusy ? 'In Progress' : 'Available',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isBusy
                                        ? AppColors.statusPending
                                        : AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (isSubstitute) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F0FE),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Substitute',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF1565C0),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              floor,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textGrey,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      // Active location — sirf jab office boy kisi task par busy ho
                      if (isBusy &&
                          currentLocation != null &&
                          currentLocation.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: AppColors.statusPending,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                activeTaskCount > 1
                                    ? 'At: $currentLocation  +${activeTaskCount - 1} more'
                                    : 'At: $currentLocation',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textDark,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            if (assignedOffices.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.meeting_room_outlined,
                    size: 13,
                    color: AppColors.textGrey,
                  ),
                  const SizedBox(width: 6),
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

            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AssignTaskScreen(
                        user: widget.user,
                        preSelectedOfficeBoy: ob,
                      ),
                    ),
                  ).then((_) => _loadOfficeBoys());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Assign Task',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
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
            const Icon(
              Icons.wifi_off_rounded,
              size: 60,
              color: AppColors.textGrey,
            ),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textGrey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadOfficeBoys,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text(
                'Retry',
                style: TextStyle(color: Colors.white),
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