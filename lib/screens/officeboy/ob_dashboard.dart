import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/officeboy_service.dart';
import '../../services/geofence_tracking_service.dart';
import '../../services/ob_presence_service.dart';
import '../auth/login_screen.dart';
import 'package:obms_app/widgets/need_time_off_banner.dart';
import '../profile/profile_screen.dart';
import '../../constants/app_strings.dart';
import 'task_View_map_screen.dart';
import 'ob_set_location_screen.dart';
import '../../services/task_seen_store.dart';
import 'dart:async';


class ObDashboard extends StatefulWidget {
  final UserModel user;
  const ObDashboard({super.key, required this.user});

  @override
  State<ObDashboard> createState() => _ObDashboardState();
}

class _ObDashboardState extends State<ObDashboard> {
  List<dynamic> _myTasks = [];
  List<dynamic> _geofenceTasks = [];
  bool _isLoading = true;
  String? _error;
  late UserModel _currentUser; // photo update ke liyea

  // 0 = My Tasks, 1 = Scheduled, 2 = GeoFence
  int _selectedTab = 0;
  // ===== START: Task Update Tracking =====
Set<int> _updatedIds = {};
Timer? _pollTimer;
// ===== END: Task Update Tracking =====

// ===== START: Building Presence (Live/Demo) =====
// Backend se aayi hui current presence (inside/outside + destination).
Map<String, dynamic>? _presence;

// UI par selected mode: "Live" ya "Demo".
String _presenceMode = 'Demo';

// Live GPS polling timer (sirf app khula hone tak).
Timer? _liveTimer;
bool _isSendingLive = false;
bool _modeSynced = false;
// ===== END: Building Presence (Live/Demo) =====


 @override
void initState() {
  super.initState();

  _currentUser = widget.user;
  _loadAll();

  // ===== START: 5 Second Polling =====
  _pollTimer = Timer.periodic(
    const Duration(seconds: 5),
    (_) => _loadAll(silent: true),
  );
  // ===== END: 5 Second Polling =====
}

 // ===== START: Load Tasks With Update Tracking =====
Future<void> _loadAll({bool silent = false}) async {
  try {
    if (!silent && mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    final results = await Future.wait<dynamic>([
      OfficeBoyService.getMyTasks(widget.user.id),
      GeofenceTrackingService.getOBGeofenceTasks(widget.user.id),
      ObPresenceService.getLocation(widget.user.id),
    ]);

    final updated = await TaskSeenStore.findUpdated(results[0] as List<dynamic>);

    if (!mounted) return;

    setState(() {
      _myTasks = results[0] as List<dynamic>;
      _geofenceTasks = results[1] as List<dynamic>;
      _presence = results[2] as Map<String, dynamic>;
      _updatedIds = updated;
      _isLoading = false;
      _error = null;
    });

    // Pehli load par server ki yaad rakhi hui mode sync karo.
    // (Server restart par presence null hoti hai, tab Demo hi rehta hai.)
    if (!_modeSynced) {
      _modeSynced = true;
      final serverMode = _presence?['mode'] as String?;
      if (serverMode == 'Live') {
        _presenceMode = 'Live';
        _startLiveTracking(showErrors: false);
      } else if (serverMode == 'Demo') {
        _presenceMode = 'Demo';
      }
    }
  } catch (e) {
    if (!mounted) return;

  if (!silent) {
  setState(() {
    _error = e.toString().replaceAll('Exception: ', '');
    _isLoading = false;
  });
}
  }
}
// ===== END: Load Tasks With Update Tracking =====

// ===== START: Building Presence (Live/Demo) Helpers =====
// Location permission (Live mode ke liye).
Future<bool> _ensureLocationPermission() async {
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) return false;

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    return false;
  }
  return true;
}

// Live GPS polling: har 10 second current position backend ko.
Future<void> _startLiveTracking({bool showErrors = true}) async {
  _liveTimer?.cancel();

  final hasPermission = await _ensureLocationPermission();
  if (!hasPermission) {
    if (mounted) setState(() => _presenceMode = 'Demo');
    if (showErrors) {
      _showSnack(
        'Location permission needed for Live mode.',
        isError: true,
      );
    }
    return;
  }

  if (!mounted) return;
  setState(() => _presenceMode = 'Live');

  // Turant ek dafa bhejo, phir har 10 second.
  await _sendLiveLocation();
  _liveTimer = Timer.periodic(
    const Duration(seconds: 10),
    (_) => _sendLiveLocation(),
  );
}

// Ek live GPS point backend ko report karta hai.
Future<void> _sendLiveLocation() async {
  if (_isSendingLive) return;
  _isSendingLive = true;
  try {
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    final result = await ObPresenceService.reportLocation(
      officeBoyAccountId: widget.user.id,
      latitude: position.latitude,
      longitude: position.longitude,
      mode: 'Live',
    );

    if (!mounted) return;

    // Card ko turant update karo (5s poll ka intezar na karo).
    setState(() => _presence = result);

    // Sirf Inside -> Outside transition par snackbar (duplicate nahi).
    if (result['exitTriggered'] == true) {
      final notified = (result['alertedFacultyCount'] as num?)?.toInt() ?? 0;
      _showSnack(
        notified > 0
            ? 'You are outside — $notified faculty notified.'
            : 'You are outside — no faculty found on your floor.',
        isError: false,
      );
    }
  } catch (_) {
    // Silent: agli cycle phir try karegi.
  } finally {
    _isSendingLive = false;
  }
}

Future<void> _stopLiveTracking() async {
  _liveTimer?.cancel();
  _liveTimer = null;
}

// Demo mode: map screen se manual location set karna.
Future<void> _openDemoLocation() async {
  await _stopLiveTracking();
  if (!mounted) return;
  setState(() => _presenceMode = 'Demo');

  final changed = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => ObSetLocationScreen(user: widget.user),
    ),
  );

  if (changed == true && mounted) {
    _loadAll(silent: true);
  }
}
// ===== END: Building Presence (Live/Demo) Helpers =====

  
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textGrey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _stopLiveTracking();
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
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

// ===== START: Safe Task Counts =====
int get _pendingCount => _myTasks
    .where((t) =>
        (t['status'] as String? ?? '').toLowerCase() == 'pending')
    .length;

int get _completedCount => _myTasks
    .where((t) =>
        (t['status'] as String? ?? '').toLowerCase() == 'completed')
    .length;


  // Scheduled = filhal same as Pending (backend mein scheduled tasks
  // alag se mark nahi ho rahe, is liye Pending hi dikha rahe hain)
  int get _scheduledCount => _pendingCount;

  int get _geofenceCount => _geofenceTasks.length;



// ===== START: Start Normal Task =====
Future<void> _startNormalTask(int taskId, String description) async {
  try {
    await OfficeBoyService.startTask(taskId);

    await TaskSeenStore.remember(taskId, description);

    if (!mounted) return;

    _showSnack('Task started!', isError: false);
    _loadAll(silent: true);
  } catch (e) {
    _showSnack(
      e.toString().replaceAll('Exception: ', ''),
      isError: true,
    );
  }
}
// ===== END: Start Normal Task =====

  Future<void> _completeNormalTask(int taskId) async {
    final confirm = await _confirmDialog('Mark this task as completed?');
    if (confirm != true) return;
    try {
      await OfficeBoyService.completeTask(taskId);
      _showSnack('Task marked as completed!', isError: false);
      _loadAll();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
    }
  }

  Future<void> _completeGeofenceTask(int id) async {
    final confirm = await _confirmDialog('Mark this geofence task as completed?');
    if (confirm != true) return;
    try {
      await GeofenceTrackingService.completeGeofenceTask(id);
      _showSnack('Geofence task completed!', isError: false);
      _loadAll();
    } catch (e) {
      _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
    }
  }

  Future<bool?> _confirmDialog(String message) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textGrey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Yes', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

    void _showTaskMap(dynamic task) {
    final lat = (task['latitude'] as num?)?.toDouble();
    final lng = (task['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) {
      _showSnack('No map coordinates saved for this location', isError: true);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TaskMapScreen(
          title: task['description'] as String? ?? '',
          locationName: task['location'] as String? ?? 'Task Location',
          latitude: lat,
          longitude: lng,
        ),
      ),
    );
  }

  // ===== START: Show Full Task Image =====
void _showFullImage(String url) {
  showDialog(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(12),
      child: InteractiveViewer(
        child: Image.network(
          url,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(
              Icons.broken_image,
              color: Colors.white,
              size: 50,
            );
          },
        ),
      ),
    ),
  );
}
// ===== END: Show Full Task Image =====

// ===== START: Stop Task Polling =====
@override
void dispose() {
  _pollTimer?.cancel();
  _liveTimer?.cancel();
  super.dispose();
}
// ===== END: Stop Task Polling =====

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadAll,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader()),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
              )
            else if (_error != null)
              SliverFillRemaining(child: _buildError())
            else ...[
              SliverToBoxAdapter(child: _buildStatCards()),
              SliverToBoxAdapter(child: _buildPresenceCard()),
              // ✅ YEH NAYI LINE ADD KARO
  SliverToBoxAdapter(
    child: NeedTimeOffBanner(
      officeBoyId: widget.user.id,
      officeBoyName: widget.user.name,
    ),
  ),
              SliverToBoxAdapter(child: _buildTabs()),
              SliverToBoxAdapter(child: _buildTabContent()),
              const SliverToBoxAdapter(child: SizedBox(height: 30)),
            ],
          ],
        ),
      ),
    );
  }

  // ── Header ──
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
      child: Row(children: [
            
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
            width: 46, height: 46,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: (_currentUser.imagePath != null &&
                    _currentUser.imagePath!.isNotEmpty)
                ? Image.network(
                    '${AppStrings.baseUrl}${_currentUser.imagePath}',
                    width: 46, height: 46, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Center(
                      child: Text(_initials(_currentUser.name),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  )
                : Center(
                    child: Text(_initials(_currentUser.name),
                        style: const TextStyle(
                            color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Welcome back',
                  style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
              const SizedBox(height: 2),
              Text(widget.user.name,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        GestureDetector(
          onTap: _loadAll,
          child: Container(
            width: 42, height: 42,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2), shape: BoxShape.circle,
            ),
            child: Stack(children: [
              const Center(
                child: Icon(Icons.notifications_outlined, color: Colors.white, size: 22),
              ),
              if (_geofenceCount > 0)
                Positioned(
                  right: 8, top: 8,
                  child: Container(
                    width: 10, height: 10,
                    decoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle),
                  ),
                ),
            ]),
          ),
        ),
        GestureDetector(
          onTap: _logout,
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2), shape: BoxShape.circle,
            ),
            child: const Icon(Icons.logout_rounded, color: Colors.white, size: 20),
          ),
        ),
      ]),
    );
  }

  // ── Stat Cards (4) ──
  Widget _buildStatCards() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Row(children: [
        Expanded(
          child: _statCard(
            icon: Icons.hourglass_empty_rounded,
            count: '$_pendingCount',
            label: 'Pending',
            color: AppColors.statusPending,
            bgColor: const Color(0xFFFFF3E0),
            isActive: _selectedTab == 0,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            icon: Icons.calendar_today_rounded,
            count: '$_scheduledCount',
            label: 'Scheduled',
            color: const Color(0xFF5C6BC0),
            bgColor: const Color(0xFFE8EAF6),
            isActive: _selectedTab == 1,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            icon: Icons.location_on_rounded,
            count: '$_geofenceCount',
            label: 'GeoFence',
            color: AppColors.primary,
            bgColor: AppColors.primaryLight,
            isActive: _selectedTab == 2,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            icon: Icons.check_circle_outline_rounded,
            count: '$_completedCount',
            label: 'Done',
            color: AppColors.statusCompleted,
            bgColor: const Color(0xFFE8F5E9),
            isActive: false,
          ),
        ),
      ]),
    );
  }

  // ── Building Presence (Live / Demo) ──
  Widget _buildPresenceCard() {
    final inside = _presence?['inside'] as bool?;
    final destination = (_presence?['destinationName'] as String?)?.trim();
    final isLive = _presenceMode == 'Live';

    final statusColor = inside == null
        ? AppColors.textGrey
        : (inside ? AppColors.statusCompleted : AppColors.warning);
    final statusText = inside == null
        ? 'NOT SET'
        : (inside ? 'INSIDE' : 'OUTSIDE');
    final statusHint = inside == null
        ? 'Set Demo location or turn on Live GPS'
        : (inside
            ? 'You are inside the university boundary'
            : (destination == null || destination.isEmpty
                ? 'You are outside the boundary'
                : 'Going to: $destination'));

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(14),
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
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.apartment_rounded,
                    color: statusColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Building Presence',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        statusHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _modeChip(
                    label: 'Live GPS',
                    icon: Icons.gps_fixed_rounded,
                    selected: isLive,
                    onTap: () {
                      if (!isLive) _startLiveTracking();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _modeChip(
                    label: 'Demo Location',
                    icon: Icons.science_rounded,
                    selected: !isLive,
                    onTap: () {
                      if (isLive) _openDemoLocation();
                    },
                  ),
                ),
              ],
            ),
            if (!isLive) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: _openDemoLocation,
                  icon: const Icon(Icons.location_on_outlined, size: 17),
                  label: const Text(
                    'Set / Change Demo Location',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _modeChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : const Color(0xFFF2F5F3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? Colors.white : AppColors.textGrey,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String count,
    required String label,
    required Color color,
    required Color bgColor,
    required bool isActive,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isActive ? Border.all(color: AppColors.primary, width: 1.5) : null,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(9)),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(height: 6),
        Text(count,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        Text(label,
            style: const TextStyle(fontSize: 10, color: AppColors.textGrey, fontWeight: FontWeight.w500)),
      ]),
    );
  }

  // ── Filter Tabs (3) ──
  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          _tabChip(index: 0, icon: Icons.bolt_rounded, label: 'My Tasks', count: _pendingCount),
          const SizedBox(width: 10),
          _tabChip(index: 1, icon: Icons.access_time_rounded, label: 'Scheduled', count: _scheduledCount),
          const SizedBox(width: 10),
          _tabChip(index: 2, icon: Icons.location_on_rounded, label: 'GeoFence', count: _geofenceCount),
        ]),
      ),
    );
  }

  Widget _tabChip({
    required int index,
    required IconData icon,
    required String label,
    required int count,
  }) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
        ),
        child: Row(children: [
          Icon(icon, size: 14, color: isSelected ? Colors.white : AppColors.textGrey),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.textDark)),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: isSelected ? Colors.white.withOpacity(0.25) : AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Text('$count',
                style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : AppColors.primary)),
          ),
        ]),
      ),
    );
  }

  // ── Tab Content ──
  Widget _buildTabContent() {
    if (_selectedTab == 2) return _buildGeofenceTab();
    return _buildMyTasksTab();
  }

  // ===== START: Show Active Tasks =====
Widget _buildMyTasksTab() {
  final activeTasks = _myTasks.where((t) {
    final status = (t['status'] as String? ?? '').toLowerCase();

    return status == 'pending' || status == 'in progress';
  }).toList();

  if (activeTasks.isEmpty) {
    return _emptyState(
      icon: Icons.assignment_turned_in_outlined,
      title: 'No active tasks!',
      subtitle: 'All caught up.',
    );
  }

  return Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
    child: Column(
      children: activeTasks
          .map((task) => _buildNormalTaskCard(task))
          .toList(),
    ),
  );
}
// ===== END: Show Active Tasks =====

  Widget _buildNormalTaskCard(dynamic task) {
    final description = task['description'] as String? ?? 'N/A';
    final assignedBy  = task['assignedBy']  as String? ?? 'N/A';
    final location    = task['location']    as String? ?? 'N/A';
    final taskId      = task['taskId']      as int;
    final status = (task['status'] as String? ?? 'Pending').toLowerCase();
    final isInProgress = status == 'in progress';
    final wasUpdated = isInProgress && _updatedIds.contains(taskId);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(description,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark)),

                    // ===== START: Updated By Teacher Badge =====
if (wasUpdated)
  GestureDetector(
    onTap: () async {
      await TaskSeenStore.markSeen(taskId, description);

      if (mounted) {
        setState(() => _updatedIds.remove(taskId));
      }
    },
    child: Container(
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.edit_note_rounded,
            size: 13,
            color: Color(0xFF1565C0),
          ),
          SizedBox(width: 4),
          Text(
            'Updated by Teacher · tap to dismiss',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1565C0),
            ),
          ),
        ],
      ),
    ),
  ),
// ===== END: Updated By Teacher Badge =====
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.school_outlined, size: 13, color: AppColors.textGrey),
              const SizedBox(width: 5),
              Text('By $assignedBy',
                  style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.location_on_outlined, size: 13, color: AppColors.textGrey),
              const SizedBox(width: 5),
              Text(location, style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
            ]),
            // ===== START: Task Reference Image =====
if ((task['imagePath'] ?? '').toString().isNotEmpty) ...[
  const SizedBox(height: 8),

  GestureDetector(
    onTap: () {
      final imageUrl =
          '${AppStrings.baseUrl}${task['imagePath']}';
      _showFullImage(imageUrl);
    },
    child: ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        '${AppStrings.baseUrl}${task['imagePath']}',
        height: 120,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(Icons.broken_image);
        },
      ),
    ),
  ),
],
// ===== END: Task Reference Image =====
            const SizedBox(height: 12),
            
              Row(children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton.icon(
                    onPressed: () => _showTaskMap(task),
                    icon: const Icon(Icons.map_outlined,
                        size: 16, color: AppColors.primary),
                    label: const Text('Show Map',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: ElevatedButton.icon(
  onPressed: () {
    if (isInProgress) {
      _completeNormalTask(taskId);
    } else {
      _startNormalTask(taskId, description);
    }
  },
  icon: Icon(
    isInProgress
        ? Icons.check_rounded
        : Icons.play_arrow_rounded,
    size: 18,
    color: Colors.white,
  ),
  label: Text(
    isInProgress ? 'Mark as Complete' : 'Start Task',
    style: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    ),
  ),
  style: ElevatedButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: Colors.white,
    disabledBackgroundColor: AppColors.primary,
    elevation: 2,
    padding: const EdgeInsets.symmetric(
      horizontal: 14,
      vertical: 10,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(11),
    ),
  ),
),
                ),
              ),
            ],
            ),


            // SizedBox(
            //   width: double.infinity,
            //   height: 42,

              // child: ElevatedButton.icon(
              //   onPressed: () => _completeNormalTask(taskId),
              //   icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
              //   label: const Text('Mark as Complete',
              //       style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
              //   style: ElevatedButton.styleFrom(
              //     backgroundColor: AppColors.primary,
              //     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
              //     elevation: 0,
              //   ),
              // ),
    
        
          ],
        ),
        ),
    );
  }

  Widget _buildGeofenceTab() {
    if (_geofenceTasks.isEmpty) {
      return _emptyState(
        icon: Icons.location_off_outlined,
        title: 'No GeoFence tasks',
        subtitle: 'Nothing armed right now.',
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('GeoFence Tasks',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textDark)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EAF6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('Total: ${_geofenceTasks.length}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF5C6BC0), fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._geofenceTasks.map((task) => _buildGeofenceCard(task)),
        ],
      ),
    );
  }

  Widget _buildGeofenceCard(dynamic task) {
    final id           = task['id'] as int;
    final facultyName  = task['facultyName'] as String? ?? 'N/A';
    final desc         = task['taskDescription'] as String? ?? '';
    final triggerType  = task['triggerType'] as String? ?? 'IN';
    final status       = task['status'] as String? ?? 'Pending';
    final isTriggered  = status == 'Triggered';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          top: BorderSide(
            color: isTriggered
                ? (triggerType == 'IN' ? AppColors.statusCompleted : Colors.orange)
                : AppColors.border,
            width: 3,
          ),
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isTriggered
                        ? (triggerType == 'IN' ? AppColors.primaryLight : const Color(0xFFFFF3E0))
                        : const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 6, height: 6,
                      decoration: BoxDecoration(
                        color: isTriggered
                            ? (triggerType == 'IN' ? AppColors.statusCompleted : Colors.orange)
                            : AppColors.textGrey,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isTriggered
                          ? (triggerType == 'IN' ? 'IN ZONE ALERT' : 'OUT ZONE ALERT')
                          : 'WAITING',
                      style: TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w800,
                        color: isTriggered
                            ? (triggerType == 'IN' ? AppColors.statusCompleted : Colors.orange)
                            : AppColors.textGrey,
                      ),
                    ),
                  ]),
                ),
                Text(
                  isTriggered ? 'Triggered' : 'Faculty Still Outside',
                  style: const TextStyle(fontSize: 11, color: AppColors.textGrey, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(desc,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textDark)),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.school_outlined, size: 13, color: AppColors.textGrey),
              const SizedBox(width: 5),
              Text('By $facultyName',
                  style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: isTriggered
                  ? ElevatedButton.icon(
                      onPressed: () => _completeGeofenceTask(id),
                      icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                      label: const Text('Mark as Complete',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.lock_outline, size: 14, color: AppColors.textGrey),
                            SizedBox(width: 6),
                            Text('Awaiting Trigger',
                                style: TextStyle(fontSize: 12, color: AppColors.textGrey, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState({required IconData icon, required String title, required String subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Center(
        child: Column(children: [
          Icon(icon, size: 56, color: AppColors.textGrey.withOpacity(0.4)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: AppColors.textDark, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
        ]),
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
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textGrey, fontSize: 14)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadAll,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text('Retry', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}