import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/faculty_service.dart';
import '../../services/geofence_tracking_service.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/foundation.dart';
import 'add_location_screen.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';


/*
AssignTaskScreen Code Explanation (Simple Language)
Yeh screen 3 kaam karti hai — bas itna samajh lo:

Now → Task abhi assign karo

Later → Task baad ke liye schedule karo (date/time ke saath)

Geofence → Task tab trigger ho jab office boy campus ke andar aaye ya bahar jaaye

Poora Flow (Step by Step)
text
Screen khulti hai
    ↓
_loadData() → Office boys + Locations API se laata hai
    ↓
User 3 modes me se ek select karta hai (Now / Later / Geofence)
    ↓
Form fill karta hai (title, description, location, office boy, image)
    ↓
_submit() button dabata hai
    ↓
Mode 2 (Geofence) hai? → _submitGeofenceTask()
Nahi? → _submitNormalTask()
    ↓
Success → Snackbar → Screen band
*/


class AssignTaskScreen extends StatefulWidget {
  final UserModel user;
  final dynamic preSelectedOfficeBoy;

  const AssignTaskScreen({
    super.key,
    required this.user,
    this.preSelectedOfficeBoy,
  });

  @override
  State<AssignTaskScreen> createState() =>
      _AssignTaskScreenState();
}

class _AssignTaskScreenState
    extends State<AssignTaskScreen> {
  final _formKey = GlobalKey<FormState>();

  // 0 = Now, 1 = Later, 2 = Geofence
  int _selectedMode = 0;

  final TextEditingController _titleController =
      TextEditingController();
  final TextEditingController _descController =
      TextEditingController();
// ===== START: Reference Image State =====
XFile? _referenceImage;
// ===== END: Reference Image State =====


  List<dynamic> _officeBoys = [];
  List<dynamic> _locations  = [];
  dynamic _selectedOfficeBoy;
  dynamic _selectedLocation;
  TimeOfDay? _selectedTime;
  DateTime? _selectedDate;

  // ── Geofence specific fields ──
  String _triggerType = 'IN';
  final TextEditingController _radiusController =
      TextEditingController(text: '300');

  GoogleMapController? _mapController;

 static const LatLng _campusCenter = LatLng(33.6432802348074, 73.07899793114673);

  double _currentRadius = 300;

  final List<String> _inChips = [
    'Make Tea',
    'Turn on AC',
    'Open Office',
    'Ready Desk',
  ];

  final List<String> _outChips = [
    'Close Office',
    'Turn off AC',
    'Lock Door',
  ];

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _radiusController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
      final results = await Future.wait([
        FacultyService.getOfficeBoysByFaculty(widget.user.id),
        FacultyService.getLocations(),
      ]);
      setState(() {
        _officeBoys = results[0];
        _locations  = results[1];
        if (widget.preSelectedOfficeBoy != null) {
          _selectedOfficeBoy = _officeBoys.firstWhere(
            (ob) => ob['id'] == widget.preSelectedOfficeBoy['id'],
            orElse: () =>
                _officeBoys.isNotEmpty ? _officeBoys[0] : null,
          );
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _loadError = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _openAddLocation() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const AddLocationScreen()),
    );
    if (result != null && mounted) {
      setState(() {
        _locations.add(result);
        _selectedLocation = result; // naya location auto-select
      });
    }
  }
  // ===== START: Reference Image Picker Methods =====

// Gallery ya Camera se image select karne ka method
Future<void> _pickReferenceImage(ImageSource source) async {
  try {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
    );

    if (picked != null && mounted) {
      setState(() {
        _referenceImage = picked;
      });
    }
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not pick image'),
      ),
    );
  }
}

// Gallery aur Camera ka selection menu
void _showImageSourceSheet() {
  showModalBottomSheet(
    context: context,
    builder: (_) => SafeArea(
      child: Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Gallery'),
            onTap: () {
              Navigator.pop(context);
              _pickReferenceImage(ImageSource.gallery);
            },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Camera'),
            onTap: () {
              Navigator.pop(context);
              _pickReferenceImage(ImageSource.camera);
            },
          ),
        ],
      ),
    ),
  );
}

// Selected image ka preview aur remove button
Widget _buildReferenceImagePicker() {
  // Agar abhi image select nahi hui
  if (_referenceImage == null) {
    return InkWell(
      onTap: _showImageSourceSheet,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 100,
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border.all(
            color: Colors.grey.shade400,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              size: 32,
              color: Colors.grey.shade600,
            ),
            const SizedBox(height: 4),
            Text(
              'Tap to add a photo',
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Agar image select ho chuki hai to preview dikhana
  return Stack(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(_referenceImage!.path),
          height: 140,
          width: 140,
          fit: BoxFit.cover,
        ),
      ),

      // Image remove karne ka X button
      Positioned(
        top: 4,
        right: 4,
        child: GestureDetector(
          onTap: () {
            setState(() {
              _referenceImage = null;
            });
          },
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.close,
              size: 16,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ],
  );
}

// ===== END: Reference Image Picker Methods =====



  Future<void> _submit() async {
    if (_selectedMode == 2) {
      await _submitGeofenceTask();
    } else {
      await _submitNormalTask();
    }
  }

  // Date + Time ko combine karke ek DateTime banata hai
  DateTime? _buildScheduledAt() {
    if (_selectedDate == null || _selectedTime == null) return null;
    return DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
  }

  Future<void> _submitNormalTask() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLocation == null) {
      _showSnack('Please select a location', isError: true);
      return;
    }
    if (_selectedOfficeBoy == null) {
      _showSnack('Please select an office boy', isError: true);
      return;
    }
    if (_selectedMode == 1 &&
        (_selectedDate == null || _selectedTime == null)) {
      _showSnack('Please select date and time', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final desc = _titleController.text.trim().isNotEmpty
          ? '${_titleController.text.trim()} — ${_descController.text.trim()}'
          : _descController.text.trim();

      await FacultyService.createTask(
        facultyAccountId:   widget.user.id,
        officeBoyAccountId: _selectedOfficeBoy['id'],
        locationId:         _selectedLocation['id'],
        description:        desc,
        taskMode:           _selectedMode == 1 ? 'later' : 'now',
        // Sahi line (String pass hogi):
scheduledAt: _selectedMode == 1 ? _buildScheduledAt()?.toIso8601String() : null,
        imagePath: _referenceImage?.path,
      );

      if (!mounted) return;
      _showSnack('Task assigned successfully!', isError: false);
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      setState(() => _isSubmitting = false);
      _showSnack(e.toString().replaceAll('Exception: ', ''),
          isError: true);
    }
  }

  Future<void> _submitGeofenceTask() async {
    if (_selectedOfficeBoy == null) {
      _showSnack('Please select an office boy', isError: true);
      return;
    }
    if (_descController.text.trim().isEmpty) {
      _showSnack('Please enter task description', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await GeofenceTrackingService.setLocationTask(
        facultyAccountId:   widget.user.id,
        officeBoyAccountId: _selectedOfficeBoy['id'],
        taskDescription:    _descController.text.trim(),
        radiusMeters:       _currentRadius,
        triggerType:        _triggerType,
      );

      if (!mounted) return;
      _showSnack('Geofence task armed successfully!', isError: false);
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      setState(() => _isSubmitting = false);
      _showSnack(e.toString().replaceAll('Exception: ', ''),
          isError: true);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Text(msg,
                  style: const TextStyle(color: Colors.white))),
        ]),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    final filtered = parts
        .where((p) =>
            !['dr.', 'prof.', 'mr.', 'ms.', 'mrs.']
                .contains(p.toLowerCase()))
        .toList();
    if (filtered.isEmpty) return name[0].toUpperCase();
    if (filtered.length == 1) return filtered[0][0].toUpperCase();
    return (filtered[0][0] + filtered[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: Column(children: [
        _buildHeader(),
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primary))
              : _loadError != null
                  ? _buildLoadError()
                  : Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                            20, 20, 20, 30),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            _buildWhenCard(),
                            const SizedBox(height: 16),
                            if (_selectedMode == 2)
                              ..._buildGeofenceContent()
                            else
                              ..._buildNormalContent(),
                            const SizedBox(height: 24),
                            _buildButtons(),
                          ],
                        ),
                      ),
                    ),
        ),
      ]),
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
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Text('Assign Task',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800)),
        ),
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.assignment_outlined,
              color: Colors.white, size: 20),
        ),
      ]),
    );
  }

  Widget _buildWhenCard() {
    return _sectionCard(
      title: 'When to Assign?',
      icon: Icons.access_time_rounded,
      child: Row(children: [
        _modeCard(index: 0, icon: Icons.bolt_rounded,
            title: 'Now', subtitle: 'Immediately'),
        const SizedBox(width: 10),
        _modeCard(index: 1, icon: Icons.calendar_today_rounded,
            title: 'Later', subtitle: 'Schedule time'),
        const SizedBox(width: 10),
        _modeCard(index: 2, icon: Icons.radar_rounded,
            title: 'Geofence', subtitle: 'On Enter/Exit'),
      ]),
    );
  }

  Widget _modeCard({
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _selectedMode == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedMode = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : const Color(0xFFF8FAF9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(children: [
            Icon(icon,
                color: isSelected ? Colors.white : AppColors.textGrey,
                size: 22),
            const SizedBox(height: 6),
            Text(title,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : AppColors.textDark)),
            Text(subtitle,
                style: TextStyle(
                    fontSize: 10,
                    color: isSelected ? Colors.white70 : AppColors.textGrey)),
            const SizedBox(height: 6),
            Container(
              width: 16, height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? Colors.white : AppColors.textGrey,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 8, height: 8,
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                      ),
                    )
                  : null,
            ),
          ]),
        ),
      ),
    );
  }

  List<Widget> _buildNormalContent() {
    return [
      _sectionCard(
        title: 'Task Details',
        icon: Icons.task_alt_rounded,
        child: Column(children: [
          _buildLabel('Task Title'),
          const SizedBox(height: 8),
          _buildTextInput(
            controller: _titleController,
            hint: 'e.g. Clean Room 301',
            maxLines: 1,
            validator: (v) =>
                v == null || v.isEmpty ? 'Please enter a task title' : null,
          ),
          const SizedBox(height: 14),
          _buildLabel('Task Description'),
          const SizedBox(height: 8),
          _buildTextInput(
            controller: _descController,
            hint: 'Enter detailed task instructions...',
            maxLines: 3,
          ),
      
      // ===== START: Reference Image UI =====

const SizedBox(height: 12),

const Text(
  'Attach Reference Image (Optional)',
  style: TextStyle(
    fontWeight: FontWeight.w600,
  ),
),

const SizedBox(height: 6),

_buildReferenceImagePicker(),

// ===== END: Reference Image UI =====
     ]),   
      ),

      const SizedBox(height: 16),
      _sectionCard(
        title: 'Assignment Criteria',
        icon: Icons.tune_rounded,
        child: Column(children: [
          if (_selectedMode == 1) ...[
            _buildLabel('Select Date'),
            const SizedBox(height: 8),
            _buildDatePicker(),
            const SizedBox(height: 14),
          ],
          // _buildLabel('Select Time'),
          // const SizedBox(height: 8),
          // _buildTimePicker(),
          const SizedBox(height: 14),
          _buildLabel('Select Location'),
          const SizedBox(height: 8),
          _buildLocationDropdown(),
        ]),
      ),
      const SizedBox(height: 16),
      _sectionCard(
        title: 'Assign To',
        icon: Icons.person_pin_rounded,
        child: Column(children: [
          _buildLabel('Staff / Office Boy'),
          const SizedBox(height: 8),
          _buildOfficeBoyDropdown(),
        ]),
      ),
    ];
  }

  List<Widget> _buildGeofenceContent() {
    final chips = _triggerType == 'IN' ? _inChips : _outChips;

    return [
      _sectionCard(
        title: 'Geofence Parameters',
        icon: Icons.my_location_rounded,
        trailing: _buildActiveModeBadge(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Campus Geo-Hub Location',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAF9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.location_on_rounded,
                      color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Main Campus (University)',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark)),
                      Text('Dept. of Computer Science & Faculty Block',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textGrey)),
                    ],
                  ),
                ),
                const Icon(Icons.lock_outline,
                    size: 16, color: AppColors.textGrey),
              ]),
            ),
            const SizedBox(height: 16),

            _buildLabel('Target Office Boy'),
            const SizedBox(height: 8),
            _buildOfficeBoyDropdown(),

            const SizedBox(height: 16),

            const Text('Trigger Condition',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _triggerType = 'IN'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _triggerType == 'IN'
                          ? AppColors.primary
                          : const Color(0xFFF8FAF9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _triggerType == 'IN'
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.login_rounded,
                            size: 16,
                            color: _triggerType == 'IN'
                                ? Colors.white
                                : AppColors.textGrey),
                        const SizedBox(width: 6),
                        Text('On Entering (IN)',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _triggerType == 'IN'
                                    ? Colors.white
                                    : AppColors.textGrey)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _triggerType = 'OUT'),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _triggerType == 'OUT'
                          ? AppColors.primary
                          : const Color(0xFFF8FAF9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _triggerType == 'OUT'
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout_rounded,
                            size: 16,
                            color: _triggerType == 'OUT'
                                ? Colors.white
                                : AppColors.textGrey),
                        const SizedBox(width: 6),
                        Text('On Exiting (OUT)',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _triggerType == 'OUT'
                                    ? Colors.white
                                    : AppColors.textGrey)),
                      ],
                    ),
                  ),
                ),
              ),
            ]),

            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Geofence Radius',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark)),
                Text('${_currentRadius.toInt()} meters',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAF9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _radiusController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                            fontSize: 14, color: AppColors.textDark),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Text('m',
                          style: TextStyle(
                              color: AppColors.textGrey, fontSize: 13)),
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () {
                  final r = double.tryParse(_radiusController.text);
                  if (r != null && r > 0) {
                    setState(() => _currentRadius = r);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
                child: const Text('Set Radius',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13)),
              ),
            ]),

            const SizedBox(height: 14),

            // Real Google Map with radius circle
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 220,
                child: GoogleMap(
                  initialCameraPosition: const CameraPosition(
                    target: _campusCenter,
                    zoom: 16,
                  ),
                  onMapCreated: (controller) =>
                      _mapController = controller,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: true,
                  mapType: MapType.normal,
                  gestureRecognizers: {
                    Factory<EagerGestureRecognizer>(
                      () => EagerGestureRecognizer(),
                    ),
                  },
                  markers: {
  Marker(
    markerId: const MarkerId('campus'),
    position: _campusCenter,
    infoWindow: const InfoWindow(title: 'Selected Location'), // Ya kuch bhi
    // Google Map apne aap us jagah ka naam dikhayega jab aap marker par tap karenge
  ),
},
                  // markers: {
                  //   const Marker(
                  //     markerId: MarkerId('campus'),
                  //     position: _campusCenter,
                  //     infoWindow: InfoWindow(title: 'Faculty Center'),
                  //   ),
                  // },
                  circles: {
                    Circle(
                      circleId: const CircleId('geofence'),
                      center: _campusCenter,
                      radius: _currentRadius,
                      fillColor: AppColors.primary.withOpacity(0.12),
                      strokeColor: AppColors.primary,
                      strokeWidth: 2,
                    ),
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.textDark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_currentRadius.toInt()}m Radius • Trigger: $_triggerType',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _sectionCard(
        title: 'Task Details',
        icon: Icons.edit_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _triggerType == 'IN'
                  ? 'Quick Suggestions (Arrival Triggers)'
                  : 'Quick Suggestions (Departure Triggers)',
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textGrey,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: chips.map((chip) {
                  final isSelected =
                      _descController.text.contains(chip);
                  return GestureDetector(
                    onTap: () {
                      final current = _descController.text;
                      setState(() {
                        _descController.text = current.isEmpty
                            ? chip
                            : '$current, $chip';
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryLight
                            : const Color(0xFFF8FAF9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Text(chip,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textDark)),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Custom Instructions / Task Notes',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark)),
            const SizedBox(height: 8),
            _buildTextInput(
              controller: _descController,
              hint: 'Enter task instructions...',
              maxLines: 4,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAF9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline, size: 13, color: AppColors.textGrey),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'This notification will automatically alert staff as soon as your GPS enters the campus boundary.',
                    style: TextStyle(fontSize: 11, color: AppColors.textGrey),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _buildActiveModeBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 6, height: 6,
          decoration: const BoxDecoration(
              color: AppColors.primary, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        const Text('Active Mode',
            style: TextStyle(
                fontSize: 10,
                color: AppColors.primary,
                fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: AppColors.primary, size: 16),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark)),
            ),
            if (trailing != null) trailing,
          ]),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(text,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark));
  }

  Widget _buildTextInput({
    required TextEditingController controller,
    required String hint,
    required int maxLines,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: const TextStyle(fontSize: 14, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textGrey, fontSize: 13),
        filled: true,
        fillColor: const Color(0xFFF8FAF9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(14),
      ),
    );
  }

  Widget _buildDatePicker() {
    return GestureDetector(
      onTap: () async {
        final d = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
                colorScheme: const ColorScheme.light(
                    primary: AppColors.primary)),
            child: child!,
          ),
        );
        if (d != null) setState(() => _selectedDate = d);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAF9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          const Icon(Icons.calendar_today_rounded,
              color: AppColors.textGrey, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _selectedDate != null
                  ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                  : 'Select date',
              style: TextStyle(
                  fontSize: 14,
                  color: _selectedDate != null
                      ? AppColors.textDark
                      : AppColors.textGrey),
            ),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded,
              color: AppColors.textGrey, size: 20),
        ]),
      ),
    );
  }

  Widget _buildTimePicker() {
    return GestureDetector(
      onTap: () async {
        final t = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.now(),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
                colorScheme: const ColorScheme.light(
                    primary: AppColors.primary)),
            child: child!,
          ),
        );
        if (t != null) setState(() => _selectedTime = t);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAF9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          const Icon(Icons.access_time_rounded,
              color: AppColors.textGrey, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _selectedTime != null
                  ? _selectedTime!.format(context)
                  : 'Select time',
              style: TextStyle(
                  fontSize: 14,
                  color: _selectedTime != null
                      ? AppColors.textDark
                      : AppColors.textGrey),
            ),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded,
              color: AppColors.textGrey, size: 20),
        ]),
      ),
    );
  }
  Widget _buildLocationDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAF9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<dynamic>(
              value: _selectedLocation,
              isExpanded: true,
              hint: const Text('Choose location...',
                  style: TextStyle(color: AppColors.textGrey, fontSize: 14)),
              dropdownColor: Colors.white,
              borderRadius: BorderRadius.circular(12),
              items: _locations.map((loc) {
                return DropdownMenuItem<dynamic>(
                  value: loc,
                  child: Row(children: [
                    const Icon(Icons.location_on_outlined,
                        color: AppColors.primary, size: 16),
                    const SizedBox(width: 8),
                    Text(loc['name'] as String,
                        style: const TextStyle(
                            fontSize: 14, color: AppColors.textDark)),
                  ]),
                );
              }).toList(),
              onChanged: (v) => setState(() => _selectedLocation = v),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // 👇 YEH NAYA BUTTON ADD HUA HAI location new add 
        TextButton.icon(
          onPressed: _openAddLocation,
          icon: const Icon(Icons.add_location_alt_outlined,
              size: 18, color: AppColors.primary),
          label: const Text('Add New Location',
              style: TextStyle(
                  color: AppColors.primary, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
  Widget _buildOfficeBoyDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<dynamic>(
          value: _selectedOfficeBoy,
          isExpanded: true,
          hint: const Text('Choose office boy...',
              style: TextStyle(color: AppColors.textGrey, fontSize: 14)),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          items: _officeBoys.map((ob) {
            final name = ob['name'] as String;
            return DropdownMenuItem<dynamic>(
              value: ob,
              child: Row(children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Center(
                    child: Text(_initials(name),
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                    ob['isSubstitute'] == true
                        ? '$name (Substitute)'
                        : name,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.textDark)),
              ]),
            );
          }).toList(),
          onChanged: (v) => setState(() => _selectedOfficeBoy = v),
        ),
      ),
    );
  }

  Widget _buildButtons() {
    final buttonLabel =
        _selectedMode == 2 ? 'Send Geofence Task' : 'Assign Task';
    final buttonIcon =
        _selectedMode == 2 ? Icons.send_rounded : Icons.check_rounded;

    return Row(children: [
      Expanded(
        child: SizedBox(
          height: 50,
          child: OutlinedButton(
            onPressed:
                _isSubmitting ? null : () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Cancel',
                style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15)),
          ),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        flex: 2,
        child: SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5))
                : Icon(buttonIcon, size: 18, color: Colors.white),
            label: Text(
              _isSubmitting ? 'Saving...' : buttonLabel,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 2,
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _buildLoadError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 60, color: AppColors.textGrey),
            const SizedBox(height: 16),
            Text(_loadError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textGrey, fontSize: 14)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: const Text('Retry', style: TextStyle(color: Colors.white)),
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
}


/*
Har Function Ka Kaam (Simple Table)
Function	Kaam
initState()	Screen start hote hi _loadData() call karta hai
_loadData()	API se office boys aur locations laata hai
_openAddLocation()	Naya location add karne wali screen kholta hai
_pickReferenceImage()	Gallery/Camera se photo leta hai
_showImageSourceSheet()	Bottom sheet dikhata hai (Gallery ya Camera choose karo)
_buildReferenceImagePicker()	Photo ka preview ya "add photo" button dikhata hai
_submit()	Decide karta hai kaunsa submit function chalega
_buildScheduledAt()	Date + Time ko ek DateTime me jodta hai
_submitNormalTask()	Now/Later task API ko bhejta hai
_submitGeofenceTask()	Geofence task API ko bhejta hai
_showSnack()	Success/Error message dikhata hai
_initials()	"Dr. Ali Khan" → "AK" bana deta hai (avatar ke liye)
build()	Poori UI banata hai
_buildHeader()	Upar wala green header
_buildWhenCard()	3 mode cards (Now/Later/Geofence)
_modeCard()	Ek mode card ka design
_buildNormalContent()	Now/Later ke liye form fields
_buildGeofenceContent()	Geofence ke liye form fields + map
_buildActiveModeBadge()	"Active Mode" wala chhota badge
_sectionCard()	White card ka reusable design
_buildLabel()	Chhota bold label
_buildTextInput()	Reusable text field
_buildDatePicker()	Date choose karne wala box
_buildTimePicker()	Time choose karne wala box (abhi comment me hai)
_buildLocationDropdown()	Location dropdown + "Add New" button
_buildOfficeBoyDropdown()	Office boy dropdown
_buildButtons()	Cancel + Assign buttons
_buildLoadError()	Error aaye to Retry screen
*/