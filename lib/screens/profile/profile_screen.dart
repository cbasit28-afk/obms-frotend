import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../constants/app_strings.dart';
import '../../services/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  final int userId;
  final String userName;

  const ProfileScreen({super.key, required this.userId, required this.userName});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color brandGreen = Color(0xFF006837);
  static const Color brandLight = Color(0xFFE8F5ED);
  static const Color appBg = Color(0xFFF4F6F8);

  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  bool _isUploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() { _isLoading = true; _error = null; });
      final data = await ProfileService.getProfile(widget.userId);
      setState(() { _profile = data; _isLoading = false; });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source, maxWidth: 800, maxHeight: 800, imageQuality: 80);
    if (picked == null) return;

    setState(() => _isUploading = true);
    try {
      final path = await ProfileService.uploadImage(widget.userId, picked.path);
      setState(() {
        _profile!['imagePath'] = path;
        _isUploading = false;
      });
      _snack('Profile picture updated', false);
    } catch (e) {
      setState(() => _isUploading = false);
      _snack(e.toString().replaceAll('Exception: ', ''), true);
    }
  }

  void _showPickerSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: brandGreen),
            title: const Text('Choose from gallery'),
            onTap: () { Navigator.pop(context); _pickAndUpload(ImageSource.gallery); },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined, color: brandGreen),
            title: const Text('Take a photo'),
            onTap: () { Navigator.pop(context); _pickAndUpload(ImageSource.camera); },
          ),
        ]),
      ),
    );
  }

  void _snack(String msg, bool isError) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: isError ? Colors.red.shade400 : brandGreen,
      behavior: SnackBarBehavior.floating,
    ));
  }

  String _initials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _profile?['imagePath']);
      },
      child: Scaffold(
      backgroundColor: appBg,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: brandGreen))
          : _error != null
              ? _buildError()
              : RefreshIndicator(
                  color: brandGreen,
                  onRefresh: _load,
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _buildHeader(),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(children: [
                          _buildInfoCard(),
                          const SizedBox(height: 14),
                          _buildRoleSection(),
                        ]),
                      ),
                    ],
                  ),
                ),
      ),
    );
  }

  // ── Header with avatar ──
  Widget _buildHeader() {
    final name = (_profile!['name'] ?? widget.userName) as String;
    final roleText = (_profile!['roleText'] ?? '') as String;
    final imagePath = _profile!['imagePath'] as String?;
    final hasImage = imagePath != null && imagePath.isNotEmpty;

    return Container(
      width: double.infinity,
      color: brandGreen,
      padding: const EdgeInsets.fromLTRB(16, 44, 16, 28),
      child: Column(children: [
        Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
  onTap: () {
    // 👇 Wapas jate waqt nayi imagePath bhejo
    Navigator.pop(context, _profile?['imagePath']); 
  },
  child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
),
        ),
        const SizedBox(height: 8),
        Stack(children: [
          CircleAvatar(
            radius: 48,
            backgroundColor: Colors.white,
            child: CircleAvatar(
              radius: 45,
              backgroundColor: brandLight,
              backgroundImage: hasImage
                  ? NetworkImage('${AppStrings.baseUrl}$imagePath')
                  : null,
              child: _isUploading
                  ? const CircularProgressIndicator(color: brandGreen)
                  : (!hasImage
                      ? Text(_initials(name),
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.w800, color: brandGreen))
                      : null),
            ),
          ),
          Positioned(
            bottom: 0, right: 0,
            child: GestureDetector(
              onTap: _isUploading ? null : _showPickerSheet,
              child: Container(
                width: 30, height: 30,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: brandGreen, width: 1.5),
                ),
                child: const Icon(Icons.camera_alt_rounded, size: 15, color: brandGreen),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Text(name,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
          child: Text(roleText,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  // ── Basic info ──
  Widget _buildInfoCard() {
    return _card(
      title: 'Account Information',
      icon: Icons.badge_outlined,
      children: [
        _row('Name', _profile!['name'] ?? '-'),
        _row('Role', _profile!['roleText'] ?? '-'),
        _row('User ID', '#${_profile!['id']}'),
      ],
    );
  }

  // ── Role-based section ──
  Widget _buildRoleSection() {
    final role = _profile!['role'] as int;
    final floors = List<String>.from(_profile!['floors'] ?? []);
    final offices = List<String>.from(_profile!['offices'] ?? []);
    final stats = (_profile!['stats'] ?? {}) as Map<String, dynamic>;

    if (role == 1) {
      return Column(children: [
        _card(title: 'Floor Duty', icon: Icons.layers_outlined, children: [
          floors.isEmpty
              ? _empty('No floor assigned')
              : Wrap(spacing: 8, runSpacing: 8, children: floors.map(_chip).toList()),
        ]),
        const SizedBox(height: 14),
        _card(title: 'Task Summary', icon: Icons.task_alt_outlined, children: [
          _row('Pending Tasks', '${stats['pendingTasks'] ?? 0}'),
          _row('Completed Tasks', '${stats['completedTasks'] ?? 0}'),
        ]),
      ]);
    }

    if (role == 2) {
      return Column(children: [
        _card(title: 'Assigned Offices', icon: Icons.meeting_room_outlined, children: [
          offices.isEmpty
              ? _empty('No office assigned')
              : Wrap(spacing: 8, runSpacing: 8, children: offices.map(_chip).toList()),
        ]),
        const SizedBox(height: 14),
        _card(title: 'Floor', icon: Icons.layers_outlined, children: [
          floors.isEmpty
              ? _empty('No floor info')
              : Wrap(spacing: 8, runSpacing: 8, children: floors.map(_chip).toList()),
        ]),
        const SizedBox(height: 14),
        _card(title: 'Activity', icon: Icons.assignment_outlined, children: [
          _row('Tasks Assigned', '${stats['tasksAssigned'] ?? 0}'),
        ]),
      ]);
    }

    // Supervisor
    return _card(title: 'Overview', icon: Icons.dashboard_outlined, children: [
      _row('Total Floors', '${stats['totalFloors'] ?? 0}'),
      _row('Office Boys', '${stats['totalOfficeBoys'] ?? 0}'),
      _row('Faculty Members', '${stats['totalFaculty'] ?? 0}'),
    ]);
  }

  // ── Small helpers ──
  Widget _card({required String title, required IconData icon, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 26, height: 26,
            decoration: BoxDecoration(color: brandLight, borderRadius: BorderRadius.circular(7)),
            child: Icon(icon, size: 14, color: brandGreen),
          ),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 12),
        const Divider(height: 1),
        const SizedBox(height: 12),
        ...children,
      ]),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: brandLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC3E6D1)),
      ),
      child: Text(text,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: brandGreen)),
    );
  }

  Widget _empty(String text) =>
      Text(text, style: const TextStyle(fontSize: 12, color: Colors.grey));

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.wifi_off_rounded, size: 50, color: Colors.grey),
          const SizedBox(height: 14),
          Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _load,
            style: ElevatedButton.styleFrom(backgroundColor: brandGreen),
            child: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ]),
      ),
    );
  }
}