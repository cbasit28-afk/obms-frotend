import 'package:flutter/material.dart';
import '../../services/leave_service.dart';
import 'supervisor_leave_review_screen.dart';

class SupervisorPendingLeavesScreen extends StatefulWidget {
  const SupervisorPendingLeavesScreen({super.key});

  @override
  State<SupervisorPendingLeavesScreen> createState() =>
      _SupervisorPendingLeavesScreenState();
}

class _SupervisorPendingLeavesScreenState
    extends State<SupervisorPendingLeavesScreen> {
  static const Color brandGreen = Color(0xFF006837);
  static const Color brandLight = Color(0xFFE8F5ED);
  static const Color appBg      = Color(0xFFF4F6F8);

  List<dynamic> _leaves = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadLeaves();
  }

  Future<void> _loadLeaves() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      final data = await LeaveService.getPendingLeaves();
      setState(() {
        _leaves = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  DateTime _parseDate(dynamic value) => DateTime.parse(value as String);

  String _formatDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return _formatDate(d);
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Future<void> _openReview(dynamic leave) async {
    final startDate = _parseDate(leave['requestedStartDate']);
    final endDate   = _parseDate(leave['requestedEndDate']);
    final createdAt = leave['createdAt'] != null
        ? _parseDate(leave['createdAt'])
        : DateTime.now();

    final officeBoyName = (leave['officeBoyName'] ?? 'Unknown') as String;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SupervisorLeaveReviewScreen(
          leaveRequestId: leave['id'],
          officeBoyName: officeBoyName,
          officeBoyInitials: _getInitials(officeBoyName),
          staffId: 'OB-${leave['officeBoyId']}',
          officeBoyAccountId: leave['officeBoyId'],
          requestedStartDate: startDate,
          requestedEndDate: endDate,
          requestedDays: leave['requestedDays'],
          reason: (leave['reason'] ?? '') as String,
          requestedAt: createdAt,
          targetFloorId: leave['targetFloorId'] ?? 1,
        ),
      ),
    );

    // Review screen se approve/reject ke baad true return hota hai
    if (result == true) {
      _loadLeaves();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: brandGreen))
                : _error != null
                    ? _buildError()
                    : _leaves.isEmpty
                        ? _buildEmpty()
                        : RefreshIndicator(
                            color: brandGreen,
                            onRefresh: _loadLeaves,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: _leaves.length,
                              itemBuilder: (context, index) =>
                                  _buildLeaveCard(_leaves[index]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: brandGreen,
      padding: const EdgeInsets.fromLTRB(16, 44, 16, 20),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Leave Requests',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                if (!_isLoading && _error == null)
                  Text('${_leaves.length} Pending',
                      style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          GestureDetector(
            onTap: _loadLeaves,
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveCard(dynamic leave) {
    final startDate = _parseDate(leave['requestedStartDate']);
    final endDate   = _parseDate(leave['requestedEndDate']);
    final createdAt = leave['createdAt'] != null
        ? _parseDate(leave['createdAt'])
        : DateTime.now();
    final officeBoyName = (leave['officeBoyName'] ?? 'Unknown') as String;
    final days = leave['requestedDays'];
    final reason = (leave['reason'] ?? '') as String;

    return GestureDetector(
      onTap: () => _openReview(leave),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Center(
                    child: Text(_getInitials(officeBoyName),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black54)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(officeBoyName,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.black87)),
                      const SizedBox(height: 2),
                      Text('Office Boy',
                          style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 6, height: 6,
                        decoration: const BoxDecoration(color: Color(0xFFF59E0B), shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    const Text('Pending',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF92400E))),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 13, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${_formatDate(startDate)} – ${_formatDate(endDate)}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('$days Day${days == 1 ? '' : 's'}',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.black87)),
                  ),
                ],
              ),
            ),
            if (reason.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('"$reason"',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.black54)),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  const Icon(Icons.access_time_rounded, size: 12, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text('Requested ${_timeAgo(createdAt)}',
                      style: const TextStyle(fontSize: 10, color: Colors.grey)),
                ]),
                const Icon(Icons.chevron_right_rounded, size: 18, color: brandGreen),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 70, height: 70,
              decoration: BoxDecoration(color: brandLight, shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_outline_rounded, size: 34, color: brandGreen),
            ),
            const SizedBox(height: 16),
            const Text('All Caught Up!',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87)),
            const SizedBox(height: 6),
            const Text('No pending leave requests right now.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey)),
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
            const Icon(Icons.wifi_off_rounded, size: 50, color: Colors.grey),
            const SizedBox(height: 14),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadLeaves,
              style: ElevatedButton.styleFrom(
                backgroundColor: brandGreen,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}