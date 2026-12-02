import 'package:flutter/material.dart';
import '../../services/leave_service.dart';

class OfficeBoyLeaveApplyScreen extends StatefulWidget {
  final int officeBoyId;
  final String officeBoyName;

  const OfficeBoyLeaveApplyScreen({
    super.key,
    required this.officeBoyId,
    required this.officeBoyName,
  });

  @override
  State<OfficeBoyLeaveApplyScreen> createState() =>
      _OfficeBoyLeaveApplyScreenState();
}

class _OfficeBoyLeaveApplyScreenState
    extends State<OfficeBoyLeaveApplyScreen> {
  static const Color brandGreen = Color(0xFF006837);
  static const Color brandDark  = Color(0xFF00542C);
  static const Color brandLight = Color(0xFFE8F5ED);
  static const Color appBg      = Color(0xFFF4F6F8);

  final _reasonController = TextEditingController();

  Map<String, dynamic>? _quota;
  bool _isLoadingQuota = true;
  String? _quotaError;

  DateTime? _startDate;
  DateTime? _endDate;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadQuota();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadQuota() async {
    try {
      setState(() {
        _isLoadingQuota = true;
        _quotaError = null;
      });
      final data = await LeaveService.getQuotaSummary(widget.officeBoyId);
      setState(() {
        _quota = data;
        _isLoadingQuota = false;
      });
    } catch (e) {
      setState(() {
        _quotaError = e.toString().replaceAll('Exception: ', '');
        _isLoadingQuota = false;
      });
    }
  }

  int get _totalDays {
    if (_startDate == null || _endDate == null) return 0;
    return _endDate!.difference(_startDate!).inDays + 1;
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: brandGreen),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;

    setState(() {
      _startDate = picked;
      // Agar end date start date se pehle ho gayi to usko bhi reset karo
      if (_endDate != null && _endDate!.isBefore(_startDate!)) {
        _endDate = null;
      }
    });
  }

  Future<void> _pickEndDate() async {
    if (_startDate == null) {
      _showSnack('Pehle Start Date select karo', isError: true);
      return;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate!,
      firstDate: _startDate!,
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: brandGreen),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;

    setState(() => _endDate = picked);
  }

  String _formatDate(DateTime? d) {
    if (d == null) return 'Select Date';
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _submit() async {
    if (_startDate == null) {
      _showSnack('Start Date select karo', isError: true);
      return;
    }
    if (_endDate == null) {
      _showSnack('End Date select karo', isError: true);
      return;
    }
    if (_reasonController.text.trim().isEmpty) {
      _showSnack('Leave ki reason likho', isError: true);
      return;
    }
    if (_reasonController.text.trim().length > 255) {
      _showSnack('Reason 255 characters se zyada nahi honi chahiye', isError: true);
      return;
    }

    // Quota check (remainingDays maloom hai to warn kardo)
    final remaining = _quota?['remainingDays'];
    if (remaining != null && _totalDays > remaining) {
      _showSnack(
        'Sirf $remaining days remaining hain, aap $_totalDays days maang rahe hain',
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await LeaveService.requestLeave(
        officeBoyAccountId: widget.officeBoyId,
        startDate: _startDate!,
        endDate: _endDate!,
        reason: _reasonController.text.trim(),
      );

      if (!mounted) return;
      _showSnack('Leave request submit ho gayi!', isError: false);
      await Future.delayed(const Duration(milliseconds: 800));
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuotaCard(),
                  const SizedBox(height: 14),
                  _buildDateCard(),
                  const SizedBox(height: 14),
                  _buildReasonCard(),
                  const SizedBox(height: 20),
                  _buildSubmitButton(),
                ],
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
          const Expanded(
            child: Text('Apply for Leave',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildQuotaCard() {
    if (_isLoadingQuota) {
      return Container(
        padding: const EdgeInsets.all(20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: const CircularProgressIndicator(color: brandGreen),
      );
    }

    if (_quotaError != null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_quotaError!,
                  style: const TextStyle(fontSize: 12, color: Colors.redAccent)),
            ),
            TextButton(
              onPressed: _loadQuota,
              child: const Text('Retry', style: TextStyle(color: brandGreen, fontSize: 12)),
            ),
          ],
        ),
      );
    }

    final total        = _quota?['totalQuota'] ?? 20;
    final remaining     = _quota?['remainingDays'] ?? 0;
    final usedThisMonth = _quota?['usedThisMonth'] ?? 0;
    final monthlyLimit  = _quota?['monthlyLimit'] ?? 3;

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
          Row(children: [
            Container(
              width: 24, height: 24,
              decoration: BoxDecoration(color: brandLight, borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.description_outlined, size: 13, color: brandGreen),
            ),
            const SizedBox(width: 8),
            const Text('YOUR LEAVE QUOTA',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.black87)),
          ]),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _quotaBox('Total Quota', '$total', 'Days', false)),
            const SizedBox(width: 8),
            Expanded(child: _quotaBox('Remaining', '$remaining', 'Days Left', true)),
          ]),
          const SizedBox(height: 8),
          _quotaBox('Used This Month', '$usedThisMonth', '/ $monthlyLimit Days', false),
        ],
      ),
    );
  }

  Widget _quotaBox(String label, String value, String suffix, bool highlighted) {
    return Container(
      width: double.infinity,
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

  Widget _buildDateCard() {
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
          Row(children: const [
            Icon(Icons.calendar_month_outlined, size: 15, color: brandGreen),
            SizedBox(width: 7),
            Text('Select Leave Dates',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.black87)),
          ]),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _dateTile('Start Date', _startDate, _pickStartDate)),
              const SizedBox(width: 10),
              Expanded(child: _dateTile('End Date', _endDate, _pickEndDate)),
            ],
          ),
          if (_totalDays > 0) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: brandLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFC3E6D1)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Days',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: brandDark)),
                  Text('$_totalDays Day${_totalDays == 1 ? '' : 's'}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: brandGreen)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dateTile(String label, DateTime? date, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.grey)),
            const SizedBox(height: 4),
            Row(children: [
              Icon(Icons.calendar_today_outlined,
                  size: 13, color: date == null ? Colors.grey : brandGreen),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  _formatDate(date),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: date == null ? Colors.grey : Colors.black87,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildReasonCard() {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: const [
                Icon(Icons.edit_note_rounded, size: 16, color: brandGreen),
                SizedBox(width: 6),
                Text('Reason for Leave',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.black87)),
              ]),
              Text('${_reasonController.text.length}/255',
                  style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            maxLength: 255,
            style: const TextStyle(fontSize: 12),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Leave ki wajah likho...',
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
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: _isSubmitting ? null : _submit,
        icon: _isSubmitting
            ? const SizedBox(
                width: 16, height: 16,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.send_rounded, size: 16, color: Colors.white),
        label: Text(
          _isSubmitting ? 'Submitting...' : 'Submit Leave Request',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: brandGreen,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
      ),
    );
  }
}