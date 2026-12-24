import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/faculty_service.dart';
import 'add_review_screen.dart';
import 'faculty_dashboard.dart';

class ViewTasksScreen extends StatefulWidget {
  final UserModel user;
  const ViewTasksScreen({super.key, required this.user});

  @override
  State<ViewTasksScreen> createState() => _ViewTasksScreenState();
}

class _ViewTasksScreenState extends State<ViewTasksScreen> {
  // ── Separate lists for each tab (from API) ──
  List<dynamic> _allTasks = [];
  List<dynamic> _pendingTasks = [];
  List<dynamic> _completedTasks = [];

  // Stats from API
  int _allCount = 0;
  int _pendingCount = 0;
  int _completedCount = 0;

  List<dynamic> _filteredTasks = [];
  bool _isLoading = true;
  String? _error;
  String _selectedFilter = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  int _currentTab = 1;

  final List<String> _filters = ['All', 'Pending', 'Completed'];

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

      // FacultyService se updated API call
      final response = await FacultyService.getFacultyTasks(widget.user.id);

      // API response parse karo
      final data = response['data'];
      final stats = response['stats'];

      setState(() {
        _allTasks = List<dynamic>.from(data['all'] ?? []);
        _pendingTasks = List<dynamic>.from(data['pending'] ?? []);
        _completedTasks = List<dynamic>.from(data['completed'] ?? []);

        _allCount = stats['allCount'] ?? 0;
        _pendingCount = stats['pendingCount'] ?? 0;
        _completedCount = stats['completedCount'] ?? 0;

        _isLoading = false;
      });

      _applyFilter();
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // ── Active tab ka list return karo, phir search lagao ──
  List<dynamic> _getActiveList() {
    switch (_selectedFilter) {
      case 'Pending':
        return _pendingTasks;
      case 'Completed':
        return _completedTasks;
      default:
        return _allTasks;
    }
  }

  void _applyFilter() {
    List<dynamic> result = _getActiveList();

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((task) {
        final desc = (task['description'] as String? ?? '').toLowerCase();
        final assignedTo = (task['officeBoyName'] as String? ?? '').toLowerCase();
        final location = (task['locationName'] as String? ?? '').toLowerCase();
        return desc.contains(q) ||
            assignedTo.contains(q) ||
            location.contains(q);
      }).toList();
    }

    setState(() => _filteredTasks = result);
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
      _searchQuery = '';
      _searchController.clear();
    });
    _applyFilter();
  }

  void _onSearchChanged(String query) {
    setState(() => _searchQuery = query);
    _applyFilter();
  }

  // ── Tab count: API se aaya hua use karo ──
  int _countByFilter(String filter) {
    switch (filter) {
      case 'Pending':
        return _pendingCount;
      case 'Completed':
        return _completedCount;
      default:
        return _allCount;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return AppColors.statusPending;
      case 'in progress':
        return const Color(0xFF1565C0);
      case 'completed':
        return AppColors.statusCompleted;
      default:
        return AppColors.textGrey;
    }
  }

  Color _statusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFFFFF3E0);
      case 'in progress':
        return const Color(0xFFE3F2FD);
      case 'completed':
        return const Color(0xFFE8F5E9);
      default:
        return const Color(0xFFF5F5F5);
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.hourglass_empty_rounded;
      case 'in progress':
        return Icons.autorenew_rounded;
      case 'completed':
        return Icons.check_circle_rounded;
      default:
        return Icons.info_outline;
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
                    child: CircularProgressIndicator(color: AppColors.primary))
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _loadTasks,
                        child: CustomScrollView(
                          slivers: [
                            SliverToBoxAdapter(child: _buildSearchBar()),
                            SliverToBoxAdapter(child: _buildFilterTabs()),
                            SliverToBoxAdapter(child: _buildTaskCount()),
                            _filteredTasks.isEmpty
                                ? SliverFillRemaining(child: _buildEmpty())
                                : SliverList(
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) =>
                                          _buildTaskCard(_filteredTasks[index]),
                                      childCount: _filteredTasks.length,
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
            'Tasks',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          Row(
            children: [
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
          onChanged: _onSearchChanged,
          style: const TextStyle(fontSize: 14, color: AppColors.textDark),
          decoration: InputDecoration(
            hintText: 'Search tasks...',
            hintStyle:
                const TextStyle(color: AppColors.textGrey, fontSize: 14),
            prefixIcon: const Icon(Icons.search_rounded,
                color: AppColors.textGrey, size: 22),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.textGrey, size: 20),
                    onPressed: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: _filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          final count = _countByFilter(filter);
          return Expanded(
            child: GestureDetector(
              onTap: () => _onFilterChanged(filter),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.white,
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
                        color: isSelected ? Colors.white : AppColors.textGrey,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color:
                            isSelected ? Colors.white : AppColors.textDark,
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

  Widget _buildTaskCount() {
    // Completed tab ke liye special label
    String label;
    if (_selectedFilter == 'Completed') {
      label = '${_filteredTasks.length} task${_filteredTasks.length == 1 ? '' : 's'} need feedback';
    } else {
      label = '${_filteredTasks.length} task${_filteredTasks.length == 1 ? '' : 's'} found';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textGrey,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                _onSearchChanged('');
              },
              child: const Text(
                'Clear search',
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

  // ── Edit task description (sirf Pending / In Progress) ──
  Future<void> _editTaskDescription(int taskId, String currentDescription) async {
    final newDescription = await showDialog<String>(
      context: context,
      builder: (_) => _EditTaskDialog(description: currentDescription),
    );

    if (newDescription == null || newDescription == currentDescription) {
      return;
    }

    try {
      await FacultyService.updateTaskDescription(
        taskId: taskId,
        facultyAccountId: widget.user.id,
        description: newDescription,
      );
      if (!mounted) return;
      _showSnack('Task updated', isError: false);
      await _loadTasks();
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
    }
  }

  void _showSnack(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: const TextStyle(color: Colors.white)),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Widget _buildTaskCard(dynamic task) {
    // ── Updated field names (API response se match) ──
    final description = task['description'] as String? ?? '';
    final assignedTo = task['officeBoyName'] as String? ?? 'N/A';
    final location = task['locationName'] as String? ?? '';
    final status = task['status'] as String? ?? '';
    final taskId = task['taskId'] as int;
    final rating = task['rating'];
    final remarks = task['remarks'] as String?;
    final taskTime = task['taskTime'] as String?;
    final isCompleted = status.toLowerCase() == 'completed';

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title + Status badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        description,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _statusBgColor(status),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_statusIcon(status),
                              size: 11, color: _statusColor(status)),
                          const SizedBox(width: 4),
                          Text(
                            status,
                            style: TextStyle(
                              fontSize: 11,
                              color: _statusColor(status),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isCompleted) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => _editTaskDescription(taskId, description),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),

                // Office Boy
                Row(
                  children: [
                    const Icon(Icons.person_outline,
                        size: 14, color: AppColors.textGrey),
                    const SizedBox(width: 5),
                    Text(
                      'Assigned to $assignedTo',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textGrey),
                    ),
                  ],
                ),
                const SizedBox(height: 5),

                // Location
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: AppColors.textGrey),
                    const SizedBox(width: 5),
                    Text(
                      location,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textGrey),
                    ),
                  ],
                ),
                const SizedBox(height: 5),

                // Task Time
                if (taskTime != null)
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded,
                          size: 14, color: AppColors.textGrey),
                      const SizedBox(width: 5),
                      Text(
                        _formatTime(taskTime),
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textGrey),
                      ),
                    ],
                  ),

                // Rating display (already rated)
                if (isCompleted && rating != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.star_rounded,
                                color: AppColors.primary, size: 16),
                            const SizedBox(width: 5),
                            Text(
                              'Rating: ${_ratingLabel(rating as int)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const Spacer(),
                            Row(
                              children: List.generate(5, (i) {
                                return Icon(
                                  i < (rating as int)
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 14,
                                  color: AppColors.primary,
                                );
                              }),
                            ),
                          ],
                        ),
                        if (remarks != null && remarks.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.format_quote_rounded,
                                  size: 14, color: AppColors.primary),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  remarks,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.primary,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Add Feedback button — completed but not yet rated
          if (isCompleted && rating == null) ...[
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AddReviewScreen(
                          user: widget.user,
                          taskId: taskId,
                          taskDescription: description,
                          assignedTo: assignedTo,
                        ),
                      ),
                    ).then((_) => _loadTasks());
                  },
                  icon: const Icon(Icons.star_outline_rounded,
                      size: 18, color: Colors.white),
                  label: const Text(
                    'Add Feedback & Rating',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────

  String _formatTime(String iso) {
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

  String _ratingLabel(int rating) {
    switch (rating) {
      case 5: return 'Excellent';
      case 4: return 'Good';
      case 3: return 'Average';
      case 2: return 'Below Average';
      case 1: return 'Poor';
      default: return '$rating / 5';
    }
  }

  Widget _buildEmpty() {
    String message;
    String sub;

    switch (_selectedFilter) {
      case 'Pending':
        message = 'No pending tasks!';
        sub = 'All tasks have been completed.';
        break;
      case 'Completed':
        message = 'No feedback pending!';
        sub = 'All completed tasks have been rated.';
        break;
      default:
        message = 'Everything is up to date!';
        sub = 'No pending actions required.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_turned_in_outlined,
              size: 64,
              color: AppColors.textGrey.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textGrey,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              sub,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppColors.textGrey, fontSize: 13),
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
            const Icon(Icons.wifi_off_rounded,
                size: 60, color: AppColors.textGrey),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppColors.textGrey, fontSize: 14),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadTasks,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label:
                  const Text('Retry', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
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
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Dashboard',
                index: 0,
                onTap: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            FacultyDashboard(user: widget.user)),
                    (route) => false,
                  );
                },
              ),
              _navItem(
                icon: Icons.assignment_outlined,
                activeIcon: Icons.assignment_rounded,
                label: 'Tasks',
                index: 1,
                onTap: () {},
              ),
              _navItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person_rounded,
                label: 'Profile',
                index: 2,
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
    required int index,
    required VoidCallback onTap,
  }) {
    final isActive = _currentTab == index;
    return GestureDetector(
      onTap: () {
        setState(() => _currentTab = index);
        onTap();
      },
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

  void _showProfileSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
            Text(
              widget.user.roleText,
              style:
                  const TextStyle(fontSize: 13, color: AppColors.textGrey),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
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
}

// Edit dialog apna TextEditingController khud manage karta hai.
// Controller dialog ke apne dispose() mein band hota hai — pop transition
// ke dauran TextField abhi attached hota hai, is liye caller se dispose
// karne par "_dependents.isEmpty" assertion aata tha.
class _EditTaskDialog extends StatefulWidget {
  final String description;

  const _EditTaskDialog({required this.description});

  @override
  State<_EditTaskDialog> createState() => _EditTaskDialogState();
}

class _EditTaskDialogState extends State<_EditTaskDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.description);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Edit Task',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 255,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(
          hintText: 'Task description',
          errorText: _errorText,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textGrey),
          ),
        ),
        ElevatedButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) {
              setState(() => _errorText = 'Description cannot be empty');
              return;
            }
            Navigator.pop(context, text);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Save',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}