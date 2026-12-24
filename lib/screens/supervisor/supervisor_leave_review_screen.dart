import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../services/leave_service.dart';

class SupervisorLeaveReviewScreen extends StatefulWidget {
  final int leaveRequestId;
  final String officeBoyName;
  final String officeBoyInitials;
  final String staffId;
  final int officeBoyAccountId;
  final DateTime requestedStartDate;
  final DateTime requestedEndDate;
  final int requestedDays;
  final String reason;
  final DateTime requestedAt;
  final int targetFloorId;

  const SupervisorLeaveReviewScreen({
    super.key,
    required this.leaveRequestId,
    required this.officeBoyName,
    required this.officeBoyInitials,
    required this.staffId,
    required this.officeBoyAccountId,
    required this.requestedStartDate,
    required this.requestedEndDate,
    required this.requestedDays,
    required this.reason,
    required this.requestedAt,
    required this.targetFloorId,
  });

  @override
  State<SupervisorLeaveReviewScreen> createState() =>
      _SupervisorLeaveReviewScreenState();
}

class _SupervisorLeaveReviewScreenState
    extends State<SupervisorLeaveReviewScreen> {
  // Colors matching the screenshot exactly
  static const Color brandGreen = Color(0xFF006837);
  static const Color brandDark  = Color(0xFF00542C);
  static const Color brandLight = Color(0xFFE8F5ED);
  static const Color appBg      = Color(0xFFF4F6F8);

  Map<String, dynamic>? _quota;
  List<dynamic> _candidates = [];
  dynamic _selectedCandidate;

  late int _approvedDays;
  DateTime? _customStartDate;

  final TextEditingController _remarksController = TextEditingController();

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _approvedDays = widget.requestedDays;
    _loadData();
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final results = await Future.wait([
        LeaveService.getQuotaSummary(widget.officeBoyAccountId),
        LeaveService.getReplacementCandidates(
          targetFloorId: widget.targetFloorId,
          startDate: widget.requestedStartDate,
          endDate: widget.requestedEndDate,
          excludeOfficeBoyId: widget.officeBoyAccountId,
        ),
      ]);

      setState(() {
        _quota = results[0] as Map<String, dynamic>;
        _candidates = results[1] as List<dynamic>;
        if (_candidates.isNotEmpty) {
          _selectedCandidate = _candidates.first; // top = recommended
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  bool get _daysModified => _approvedDays != widget.requestedDays;

  // Dates badalne par candidates dobara load karo taake jo office boy
  // naye range mein leave par hai wo select na ho sake.
  Future<void> _refreshCandidates() async {
    final start = _customStartDate ?? widget.requestedStartDate;
    final end = start.add(Duration(days: _approvedDays - 1));
    try {
      final candidates = await LeaveService.getReplacementCandidates(
        targetFloorId: widget.targetFloorId,
        startDate: start,
        endDate: end,
        excludeOfficeBoyId: widget.officeBoyAccountId,
      );
      if (!mounted) return;
      setState(() {
        _candidates = candidates;
        final selectedId = _selectedCandidate?['id'];
        final stillAvailable =
            candidates.any((c) => c['id'] == selectedId);
        if (!stillAvailable) {
          _selectedCandidate =
              candidates.isNotEmpty ? candidates.first : null;
        }
      });
    } catch (_) {
      // Refresh fail ho to purani list hi rehne do; approve par
      // backend dobara validate karta hai.
    }
  }

  void _incrementDays() {
    setState(() => _approvedDays++);
    _refreshCandidates();
  }

  void _decrementDays() {
    if (_approvedDays > 1) {
      setState(() => _approvedDays--);
      _refreshCandidates();
    }
  }

  Future<void> _pickExactDates() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(
        start: widget.requestedStartDate,
        end: widget.requestedEndDate,
      ),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: brandGreen),
        ),
        child: child!,
      ),
    );
    if (range != null) {
      setState(() {
        _customStartDate = range.start;
        _approvedDays = range.end.difference(range.start).inDays + 1;
      });
      _refreshCandidates();
    }
  }

  Future<void> _approveAndSwap() async {
    if (_selectedCandidate == null) {
      _showSnack('Please select a substitute office boy', isError: true);
      return;
    }
    if (_daysModified && _remarksController.text.trim().isEmpty) {
      _showSnack('Remarks are required because approved days were modified',
          isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await LeaveService.approveAndSwap(
        leaveRequestId: widget.leaveRequestId,
        approvedDays: _approvedDays,
        customApprovedStartDate: _customStartDate,
        replacementOfficeBoyId: _selectedCandidate['id'],
        supervisorRemarks: _remarksController.text.trim().isEmpty
            ? null
            : _remarksController.text.trim(),
      );

      if (!mounted) return;
      _showSnack('Leave approved and duty swapped!', isError: false);
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      setState(() => _isSubmitting = false);
      _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
    }
  }

  Future<void> _reject() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reject Request',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to reject this leave request?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textGrey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Reject', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isSubmitting = true);
    try {
      await LeaveService.reject(
        leaveRequestId: widget.leaveRequestId,
        supervisorRemarks: _remarksController.text.trim().isEmpty
            ? null
            : _remarksController.text.trim(),
      );
      if (!mounted) return;
      _showSnack('Leave request rejected', isError: false);
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      setState(() => _isSubmitting = false);
      _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: isError ? Colors.red.shade400 : brandGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  String _formatDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBg,
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeader(),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: brandGreen))
                    : _error != null
                        ? _buildError()
                        : SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildStatusPills(),
                                const SizedBox(height: 14),
                                _buildQuotaSummaryCard(),
                                const SizedBox(height: 14),
                                _buildEmployeeRequestCard(),
                                const SizedBox(height: 14),
                                _buildDutySwapCard(),
                              ],
                            ),
                          ),
              ),
            ],
          ),
          if (!_isLoading && _error == null)
            Positioned(left: 0, right: 0, bottom: 0, child: _buildBottomButtons()),
        ],
      ),
    );
  }

  // ── Header ──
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
          const Expanded(
            child: Text('Leave Requests',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.school_outlined, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.person_outline, color: Colors.white, size: 16),
          ),
        ],
      ),
    );
  }

  // ── Status Pills ──
  Widget _buildStatusPills() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: brandLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFC3E6D1)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 7, height: 7,
                decoration: const BoxDecoration(color: brandGreen, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            const Text('Pending Requests (1 Active)',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: brandGreen)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.shield_outlined, size: 13, color: Colors.grey),
            const SizedBox(width: 5),
            const Text('Supervisor Review Mode',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.black54)),
          ]),
        ),
      ],
    );
  }

  // ── Quota Summary Card ──
  Widget _buildQuotaSummaryCard() {
    final total          = _quota?['totalQuota'] ?? 20;
    final remaining       = _quota?['remainingDays'] ?? 0;
    final usedThisMonth   = _quota?['usedThisMonth'] ?? 0;
    final monthlyLimit    = _quota?['monthlyLimit'] ?? 3;
    final usedThisYear    = _quota?['totalUsedThisYear'] ?? 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD1FAE5)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(children: [
                  Container(
                    width: 24, height: 24,
                    decoration: BoxDecoration(color: brandLight, borderRadius: BorderRadius.circular(6)),
                    child: const Icon(Icons.description_outlined, size: 13, color: brandGreen),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        children: [
                          const TextSpan(text: 'LEAVE QUOTA SUMMARY ',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.black87)),
                          TextSpan(text: '(${widget.officeBoyName})',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(widget.staffId,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: brandGreen)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _quotaBox('Total Quota', '$total', 'Days', false)),
            const SizedBox(width: 8),
            Expanded(child: _quotaBox('Remaining', '$remaining', 'Days Left', true)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _quotaBox('Used This Month', '$usedThisMonth', '/ $monthlyLimit Days', false)),
            const SizedBox(width: 8),
            Expanded(child: _quotaBox('Total Used This Year', '$usedThisYear', 'Days', false)),
          ]),
        ],
      ),
    );
  }

  Widget _quotaBox(String label, String value, String suffix, bool highlighted) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFFF0F9F3) : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: highlighted ? const Color(0xFFC3E6D1) : const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
                  color: highlighted ? brandGreen : Colors.grey)),
          const SizedBox(height: 3),
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text(value,
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w800,
                    color: highlighted ? brandGreen : Colors.black87)),
            const SizedBox(width: 4),
            Text(suffix,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
                    color: highlighted ? Colors.green.shade700 : Colors.grey)),
          ]),
        ],
      ),
    );
  }

  // ── Employee Request Card ──
  Widget _buildEmployeeRequestCard() {
    return Container(
      padding: const EdgeInsets.all(16),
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
              Expanded(
                child: Row(children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Center(
                      child: Text(widget.officeBoyInitials,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black54)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.officeBoyName,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.black87)),
                      const SizedBox(height: 2),
                      Text('Office Boy • Staff ID: ${widget.staffId}',
                          style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ]),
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
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('REQUESTED DURATION',
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.grey, letterSpacing: 0.3)),
                          const SizedBox(height: 4),
                          Row(children: [
                            const Icon(Icons.calendar_today_outlined, size: 13, color: Colors.grey),
                            const SizedBox(width: 5),
                            Text(
                              '${_formatDate(widget.requestedStartDate)} – ${_formatDate(widget.requestedEndDate)}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
                            ),
                          ]),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('${widget.requestedDays} Days',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black87)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: const [
                      Icon(Icons.edit_outlined, size: 14, color: brandGreen),
                      SizedBox(width: 6),
                      Text('Approved Days',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87)),
                    ]),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFC3E6D1)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Row(children: [
                        _counterButton(Icons.remove, _decrementDays),
                        SizedBox(
                          width: 30,
                          child: Text('$_approvedDays',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: brandGreen)),
                        ),
                        _counterButton(Icons.add, _incrementDays),
                        const SizedBox(width: 4),
                        const Text('Days', style: TextStyle(fontSize: 10, color: Colors.grey)),
                      ]),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _pickExactDates,
                    icon: const Icon(Icons.calendar_month_outlined, size: 12, color: brandGreen),
                    label: const Text('Edit by exact dates',
                        style: TextStyle(fontSize: 11, color: brandGreen, fontWeight: FontWeight.w600)),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text('Reason for Leave',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            child: Text('"${widget.reason}"',
                style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.black87)),
          ),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.access_time_rounded, size: 13, color: Colors.grey),
            const SizedBox(width: 5),
            Text('Requested ${_formatDate(widget.requestedAt)}',
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
        ],
      ),
    );
  }

  Widget _counterButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 22, height: 22,
        alignment: Alignment.center,
        child: Icon(icon, size: 13, color: Colors.grey.shade700),
      ),
    );
  }

  // ── Duty Swap Card ──
  Widget _buildDutySwapCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 24, height: 24,
              decoration: BoxDecoration(color: brandLight, borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.swap_horiz_rounded, size: 14, color: brandGreen),
            ),
            const SizedBox(width: 8),
            const Text('Duty Swap & Approval Details',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.black87)),
          ]),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          RichText(
            text: const TextSpan(
              children: [
                TextSpan(text: 'Select substitute office boy ',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87)),
                TextSpan(text: '*', style: TextStyle(fontSize: 12, color: Colors.red)),
              ],
            ),
          ),
          const SizedBox(height: 3),
          const Text('Available Staff on Duty',
              style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          if (_candidates.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.center,
              child: const Text('No eligible office boys available on this floor',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            )
          else
            ..._candidates.map((c) => _candidateTile(c)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _daysModified
                    ? 'Supervisor Remarks / Reason (Required)'
                    : 'Supervisor Remarks / Reason (Required if days modified)',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87),
              ),
              const Text('Max 250', style: TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _remarksController,
            maxLines: 2,
            maxLength: 250,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Add a note for the office boy...',
              hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
              counterText: '',
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: brandGreen, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline, size: 12, color: Colors.grey),
            const SizedBox(width: 5),
            Expanded(
              child: Text('This message will be visible to ${widget.officeBoyName} and the designated substitute.',
                  style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _candidateTile(dynamic candidate) {
    final isSelected = _selectedCandidate != null &&
        _selectedCandidate['id'] == candidate['id'];
    final isRecommended = candidate['isRecommended'] == true;
    final initials = _getInitials(candidate['name'] as String);

    return GestureDetector(
      onTap: () => setState(() => _selectedCandidate = candidate),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F9F3) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? brandGreen : Colors.grey.shade200,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: isSelected ? brandGreen : const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
                border: isSelected ? null : Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Center(
                child: Text(initials,
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : Colors.black54)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text(candidate['name'] as String,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: Colors.black87)),
                    if (isRecommended) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('Recommended',
                            style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: brandGreen)),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 2),
                  Row(children: [
                    if (isSelected)
                      Container(width: 5, height: 5,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                    Text(
                      '${candidate['floor'] ?? 'N/A'} • ${candidate['workloadLabel']} (${candidate['pendingTaskCount']} Task${candidate['pendingTaskCount'] == 1 ? '' : 's'})',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected ? Colors.green.shade700 : Colors.grey,
                      ),
                    ),
                  ]),
                ],
              ),
            ),
            Container(
              width: 16, height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? brandGreen : Colors.grey.shade300, width: 2),
                color: Colors.white,
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 8, height: 8,
                        decoration: const BoxDecoration(color: brandGreen, shape: BoxShape.circle),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  // ── Bottom Buttons ──
  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.97),
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SafeArea(
        top: false,
        child: Row(children: [
          Expanded(
            child: SizedBox(
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _isSubmitting ? null : _reject,
                icon: const Icon(Icons.close_rounded, size: 15, color: Color(0xFFBE123C)),
                label: const Text('Reject',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFBE123C))),
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFF1F2),
                  side: BorderSide(color: Colors.red.shade100),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 44,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _approveAndSwap,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 14, height: 14,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                label: Text(_isSubmitting ? 'Processing...' : 'Approve & Swap',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
          ),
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
            const Icon(Icons.wifi_off_rounded, size: 50, color: Colors.grey),
            const SizedBox(height: 14),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadData,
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