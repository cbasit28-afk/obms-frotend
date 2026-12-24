import 'api_service.dart';

class LeaveService {

  // Quota summary
  static Future<Map<String, dynamic>> getQuotaSummary(int officeBoyId) async {
    final res = await ApiService.get('/api/leave/quota-summary/$officeBoyId');
    return res as Map<String, dynamic>;
  }

  // Replacement candidates (workload-aware, sorted)
  static Future<List<dynamic>> getReplacementCandidates({
    required int targetFloorId,
    required DateTime startDate,
    required DateTime endDate,
    int? excludeOfficeBoyId,
  }) async {
    var query =
        'targetFloorId=$targetFloorId'
        '&startDate=${startDate.toIso8601String()}'
        '&endDate=${endDate.toIso8601String()}';
    if (excludeOfficeBoyId != null) {
      query += '&excludeOfficeBoyId=$excludeOfficeBoyId';
    }
    final res = await ApiService.get('/api/leave/replacement-candidates?$query');
    return res as List<dynamic>;
  }

  // Approve & Swap
  static Future<void> approveAndSwap({
    required int leaveRequestId,
    required int approvedDays,
    DateTime? customApprovedStartDate,
    required int replacementOfficeBoyId,
    String? supervisorRemarks,
  }) async {
    await ApiService.post('/api/leave/approve-and-swap', {
      'leaveRequestId':           leaveRequestId,
      'approvedDays':             approvedDays,
      'customApprovedStartDate':  customApprovedStartDate?.toIso8601String(),
      'replacementOfficeBoyId':   replacementOfficeBoyId,
      'supervisorRemarks':        supervisorRemarks,
    });
  }

  // Reject
  static Future<void> reject({
    required int leaveRequestId,
    String? supervisorRemarks,
  }) async {
    await ApiService.post('/api/leave/reject', {
      'leaveRequestId':    leaveRequestId,
      'supervisorRemarks': supervisorRemarks,
    });
  }

  // Pending leaves list (Supervisor)
  static Future<List<dynamic>> getPendingLeaves() async {
    final res = await ApiService.get('/api/leave/pending');
    return res as List<dynamic>;
  }

  // OfficeBoy leave request submit kare
  static Future<void> requestLeave({
    required int officeBoyAccountId,
    required DateTime startDate,
    required DateTime endDate,
    String? reason,
  }) async {
    await ApiService.post('/api/leave/request', {
      'officeBoyAccountId': officeBoyAccountId,
      'startDate':          startDate.toIso8601String(),
      'endDate':            endDate.toIso8601String(),
      'reason':             reason,
    });
  }
}