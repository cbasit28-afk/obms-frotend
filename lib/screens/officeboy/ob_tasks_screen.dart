import 'package:flutter/material.dart';
import 'package:obms_app/screens/auth/login_screen.dart';
import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/officeboy_service.dart';
import 'ob_dashboard.dart';
import '../../services/task_seen_store.dart';

class ObTasksScreen extends StatefulWidget {
  final UserModel user;
  const ObTasksScreen({super.key, required this.user});

  @override
  State<ObTasksScreen> createState() => _ObTasksScreenState();
}

class _ObTasksScreenState extends State<ObTasksScreen> {
  List<dynamic> _allTasks = [];
  List<dynamic> _filteredTasks = [];
  bool _isLoading = true;
  String? _error;
  String _selectedFilter = 'All';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

final List<String> _filters = [
  'All',
  'Pending',
  'In Progress',
  'Completed',
];

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      final data = await OfficeBoyService.getMyTasks(widget.user.id);
      // Sort: newest first
      data.sort((a, b) {
        final aTime =
            DateTime.tryParse(a['taskTime'] ?? '') ?? DateTime(0);
        final bTime =
            DateTime.tryParse(b['taskTime'] ?? '') ?? DateTime(0);
        return bTime.compareTo(aTime);
      });
      setState(() {
        _allTasks = data;
        _isLoading = false;
        _applyFilter();
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _applyFilter() {
    List<dynamic> result = List.from(_allTasks);

    // Status filter
    if (_selectedFilter != 'All') {
      result = result
          .where((t) =>
              (t['status'] as String).toLowerCase() ==
              _selectedFilter.toLowerCase())
          .toList();
    }

    // Search filter
    if (_searchQuery.isNotEmpty) {
      result = result.where((t) {
        final desc =
            (t['description'] as String? ?? '').toLowerCase();
        final by =
            (t['assignedBy'] as String? ?? '').toLowerCase();
        final loc =
            (t['location'] as String? ?? '').toLowerCase();
        return desc.contains(_searchQuery) ||
            by.contains(_searchQuery) ||
            loc.contains(_searchQuery);
      }).toList();
    }

    setState(() => _filteredTasks = result);
  }

  int _countByStatus(String status) {
    if (status == 'All') return _allTasks.length;
    return _allTasks
        .where((t) =>
            (t['status'] as String).toLowerCase() ==
            status.toLowerCase())
        .length;
  }

  String _formatTime(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso);
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays == 1) return 'Yesterday';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  // ===== START: Start Task From Tasks Screen =====
Future<void> _startTask(int taskId, String description) async {
  try {
    await OfficeBoyService.startTask(taskId);

    await TaskSeenStore.remember(taskId, description);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Task started!'),
        backgroundColor: AppColors.success,
      ),
    );

    await _loadTasks();
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          e.toString().replaceAll('Exception: ', ''),
        ),
        backgroundColor: AppColors.error,
      ),
    );
  }
}
// ===== END: Start Task From Tasks Screen =====

  Future<void> _completeTask(int taskId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Complete Task',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text(
            'Are you sure you want to mark this task as completed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textGrey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Yes, Complete',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await OfficeBoyService.completeTask(taskId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_outline,
                  color: Colors.white, size: 18),
              SizedBox(width: 10),
              Text('Task marked as completed!',
                  style: TextStyle(color: Colors.white)),
            ],
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
      _loadTasks();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceAll('Exception: ', ''),
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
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
                    child: CircularProgressIndicator(
                        color: AppColors.primary))
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _loadTasks,
                        child: CustomScrollView(
                          slivers: [
                            SliverToBoxAdapter(
                                child: _buildSearchBar()),
                            SliverToBoxAdapter(
                                child: _buildFilterTabs()),
                            SliverToBoxAdapter(
                                child: _buildCountLabel()),
                            _filteredTasks.isEmpty
                                ? SliverFillRemaining(
                                    child: _buildEmpty())
                                : SliverList(
                                    delegate:
                                        SliverChildBuilderDelegate(
                                      (ctx, i) => _buildTaskCard(
                                          _filteredTasks[i]),
                                      childCount:
                                          _filteredTasks.length,
                                    ),
                                  ),
                            const SliverToBoxAdapter(
                                child: SizedBox(height: 20)),
                          ],
                        ),
                      ),
          ),
          _buildBottomNav(),
        ],
      ),
    );
  }

  // ── Header ──────────────────────────────────────────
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'My Tasks',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          Row(
            children: [
              // Refresh
              GestureDetector(
                onTap: _loadTasks,
                child: Container(
                  width: 38,
                  height: 38,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.refresh_rounded,
                      color: Colors.white, size: 20),
                ),
              ),
              // Avatar
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    _initials(widget.user.name),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Search Bar ──────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (val) {
            setState(() => _searchQuery = val.toLowerCase());
            _applyFilter();
          },
          style: const TextStyle(
              fontSize: 14, color: AppColors.textDark),
          decoration: InputDecoration(
            hintText: 'Search tasks...',
            hintStyle: const TextStyle(
                color: AppColors.textGrey, fontSize: 14),
            prefixIcon: const Icon(Icons.search_rounded,
                color: AppColors.textGrey, size: 22),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.textGrey, size: 20),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                      _applyFilter();
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }

  // ── Filter Tabs ─────────────────────────────────────
  Widget _buildFilterTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        children: _filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          final count = _countByStatus(filter);
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedFilter = filter);
                _applyFilter();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      filter,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textGrey,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Count Label ─────────────────────────────────────
  Widget _buildCountLabel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_filteredTasks.length} task${_filteredTasks.length == 1 ? '' : 's'} found',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textGrey,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (_selectedFilter != 'All')
            GestureDetector(
              onTap: () {
                setState(() => _selectedFilter = 'All');
                _applyFilter();
              },
              child: const Text(
                'Clear filter',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Task Card ───────────────────────────────────────
  // ============================================================
  // START: Build Task Card
  //
  // Is method ka kaam:
  // 1. Har task ki description aur details show karna.
  // 2. Task ka current status show karna.
  // 3. Pending task par Start Task button show karna.
  // 4. In Progress task par Mark as Complete button show karna.
  // 5. Completed task par completion message show karna.
  // ============================================================

  Widget _buildTaskCard(dynamic task) {

    // Task ki description database se lena.
    // Agar description available na ho to N/A show hoga.
    final description =
        task['description'] as String? ?? 'N/A';

    // Faculty ka naam jis ne task assign kiya.
    final assignedBy =
        task['assignedBy'] as String? ?? 'N/A';

    // Task ki location.
    final location =
        task['location'] as String? ?? 'N/A';

    // Database se task ka current status lena.
    final status =
        task['status'] as String? ?? 'Pending';

    // Task ki unique ID lena.
    // Isi ID se Start aur Complete API call hongi.
    final taskId = task['taskId'] as int;

    // Task assign hone ka time lena.
    final taskTime =
        task['taskTime'] as String? ?? '';

    // Check karna ke task Pending hai ya nahi.
    final isPending =
        status.toLowerCase() == 'pending';

    // Check karna ke task In Progress hai ya nahi.
    final isInProgress =
        status.toLowerCase() == 'in progress';

    // Check karna ke task Completed hai ya nahi.
    final isCompleted =
        status.toLowerCase() == 'completed';

    // Task card return karna.
    return Container(

      // Card ke bahar spacing.
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),

      // Card ka design.
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),

        // Card ke neeche halka shadow.
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ==================================================
          // TOP COLOR BAR
          // Pending = Orange
          // In Progress = Blue
          // Completed = Green
          // ==================================================

          Container(
            height: 3,

            decoration: BoxDecoration(

              // Status ke mutabiq top bar ka color.
              color: isPending
                  ? AppColors.statusPending
                  : isInProgress
                      ? const Color(0xFF1565C0)
                      : AppColors.statusCompleted,

              // Top corners round rakhna.
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
          ),

          // Card ka main content.
          Padding(
            padding: const EdgeInsets.all(14),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ==========================================
                // TASK DESCRIPTION + STATUS BADGE
                // ==========================================

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // Task ki description.
                    Expanded(
                      child: Text(
                        description,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Status badge show karna.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),

                      decoration: BoxDecoration(

                        // Status ke mutabiq background color.
                        color: isPending
                            ? const Color(0xFFFFF3E0)
                            : isInProgress
                                ? const Color(0xFFE3F2FD)
                                : const Color(0xFFE8F5E9),

                        borderRadius: BorderRadius.circular(20),
                      ),

                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [

                          // Status ke mutabiq icon.
                          Icon(
                            isPending
                                ? Icons.hourglass_empty_rounded
                                : isInProgress
                                    ? Icons.play_circle_outline_rounded
                                    : Icons.check_circle_rounded,

                            size: 11,

                            // Icon ka color.
                            color: isPending
                                ? AppColors.statusPending
                                : isInProgress
                                    ? const Color(0xFF1565C0)
                                    : AppColors.statusCompleted,
                          ),

                          const SizedBox(width: 4),

                          // Status ka text.
                          Text(
                            status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,

                              // Text ka color.
                              color: isPending
                                  ? AppColors.statusPending
                                  : isInProgress
                                      ? const Color(0xFF1565C0)
                                      : AppColors.statusCompleted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // ==========================================
                // ASSIGNED BY
                // ==========================================

                Row(
                  children: [
                    const Icon(
                      Icons.school_outlined,
                      size: 13,
                      color: AppColors.textGrey,
                    ),

                    const SizedBox(width: 5),

                    // Faculty ka naam show karna.
                    Text(
                      'By $assignedBy',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                // ==========================================
                // TASK LOCATION
                // ==========================================

                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 13,
                      color: AppColors.textGrey,
                    ),

                    const SizedBox(width: 5),

                    // Location ka naam show karna.
                    Text(
                      location,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                // ==========================================
                // TASK TIME
                // ==========================================

                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 13,
                      color: AppColors.textGrey,
                    ),

                    const SizedBox(width: 5),

                    // Time ko readable format mein show karna.
                    Text(
                      _formatTime(taskTime),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),

                // ==========================================
                // START TASK / COMPLETE TASK BUTTONS
                // ==========================================

                // Button sirf Pending aur In Progress
                // tasks ke liye show hoga.
                if (isPending || isInProgress) ...[

                  const SizedBox(height: 12),

                  const Divider(
                    height: 1,
                    color: AppColors.border,
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 44,

                    child: ElevatedButton.icon(

                      // Button press hone par action.
                      onPressed: () {

                        // Agar task In Progress hai,
                        // to Complete API call hogi.
                        if (isInProgress) {
                          _completeTask(taskId);
                        }

                        // Agar task Pending hai,
                        // to Start API call hogi.
                        else {
                          _startTask(taskId, description);
                        }
                      },

                      // Status ke mutabiq button icon.
                      icon: Icon(
                        isInProgress
                            ? Icons.check_rounded
                            : Icons.play_arrow_rounded,
                        size: 16,
                        color: Colors.white,
                      ),

                      // Status ke mutabiq button text.
                      label: Text(
                        isInProgress
                            ? 'Mark as Complete'
                            : 'Start Task',

                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),

                      // Button ka design.
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),

                        elevation: 0,
                      ),
                    ),
                  ),
                ],

                // ==========================================
                // COMPLETED TASK MESSAGE
                // ==========================================

                // Ye message sirf Completed task par show hoga.
                // In Progress task par nahi.
                if (isCompleted) ...[

                  const SizedBox(height: 10),

                  const Divider(
                    height: 1,
                    color: AppColors.border,
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [

                      // Green completed icon.
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: AppColors.statusCompleted,
                      ),

                      const SizedBox(width: 6),

                      // Completion message.
                      const Text(
                        'Task completed successfully',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.statusCompleted,
                          fontWeight: FontWeight.w600,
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
    );
  }

  // ============================================================
  // END: Build Task Card
  // ============================================================


  // ── Empty State ─────────────────────────────────────
  Widget _buildEmpty() {
    String message;
    String subtitle;
    IconData icon;

    if (_selectedFilter == 'Pending') {
      icon = Icons.assignment_turned_in_outlined;
      message = 'No Pending Tasks!';
      subtitle = 'All tasks have been completed.';
    } else if (_selectedFilter == 'Completed') {
      icon = Icons.assignment_outlined;
      message = 'No Completed Tasks Yet';
      subtitle = 'Complete your pending tasks first.';
    }
    else if (_selectedFilter == 'In Progress') {
  icon = Icons.play_circle_outline_rounded;
  message = 'No Tasks In Progress';
  subtitle = 'Start a pending task to see it here.';
}

     else {
      icon = Icons.assignment_outlined;
      message = 'No Tasks Assigned Yet';
      subtitle = 'Your tasks will appear here.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 64,
                color: AppColors.textGrey.withOpacity(0.4)),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                color: AppColors.textDark,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textGrey,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Error ───────────────────────────────────────────
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 60, color: AppColors.textGrey),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textGrey, fontSize: 14),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadTasks,
              icon: const Icon(Icons.refresh_rounded,
                  color: Colors.white),
              label: const Text('Retry',
                  style: TextStyle(color: Colors.white)),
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

  // ── Bottom Navigation ───────────────────────────────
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
          padding: const EdgeInsets.symmetric(
              horizontal: 20, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Dashboard',
                isActive: false,
                onTap: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ObDashboard(user: widget.user),
                    ),
                    (route) => false,
                  );
                },
              ),
              _navItem(
                icon: Icons.assignment_outlined,
                activeIcon: Icons.assignment_rounded,
                label: 'Tasks',
                isActive: true,
                onTap: () {},
              ),
              _navItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person_rounded,
                label: 'Profile',
                isActive: false,
                onTap: _showProfileSheet,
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
        padding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 8),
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
              color: isActive
                  ? AppColors.primary
                  : AppColors.textGrey,
              size: 24,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: isActive
                    ? AppColors.primary
                    : AppColors.textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showProfileSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  _initials(widget.user.name),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.user.name,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Office Boy',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const LoginScreen()
                            .runtimeType ==
                            ObDashboard
                        ? ObDashboard(user: widget.user)
                        : ObDashboard(user: widget.user)),
                    (route) => false,
                  );
                },
                icon: const Icon(Icons.logout_rounded,
                    color: Colors.white, size: 18),
                label: const Text('Logout',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}