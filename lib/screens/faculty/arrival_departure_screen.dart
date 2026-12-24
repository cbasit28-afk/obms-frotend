// ═════════════════════════════════════════════════════════════════
// YAHAN SE PURANA "SET LOCATION TASK" SCREEN KA CODE SHURU HOTA HAI
// (Yeh purana Arrival/Departure + live region-check screen tha. Naye
//  manual "Set Location" map screen ne isay replace kar diya hai, is
//  liye pura screen comment kar diya gaya hai — delete nahi kiya.)
// ═════════════════════════════════════════════════════════════════
/*
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart'; // ✅ Added for persistent storage
import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/tracking_service.dart';

class ArrivalDepartureScreen extends StatefulWidget {
  final UserModel user;
  const ArrivalDepartureScreen({super.key, required this.user});

  @override
  State<ArrivalDepartureScreen> createState() => _ArrivalDepartureScreenState();
}

class _ArrivalDepartureScreenState extends State<ArrivalDepartureScreen> {
  // Task type — Arrival ya Departure
  String _selectedType = 'Arrival';
  final TextEditingController _taskController = TextEditingController();

  // Map
  GoogleMapController? _mapController;
  LatLng? _selectedPoint;
  Set<Marker> _markers = {};

  // University center — apni university ki actual coordinates yahan dalo
  static const LatLng _universityCenter = LatLng(33.6432473970169, 73.0787325069505);
  static const double _universityRadius = 100; // meters

  bool _isSubmitting = false;
  bool _isCheckingRegion = false;
  String? _regionMessage;
  bool? _isInsideRegion;

  // ══════════════════════════════════════════════════════
  // ✅ PERSISTENT INPUT LOGIC: initState mein SharedPreferences
  //    se saved task utha kar text field mein wapis dalna.
  //    Agar teacher ne pehle kuch likha tha aur app band kar di,
  //    toh wapis aane par text field empty nahi hogi.
  // ══════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    _loadSavedTask(); // Load saved task from SharedPreferences
  }

  /// SharedPreferences se pehle se saved task utha kar text field mein set karega
  Future<void> _loadSavedTask() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTask = prefs.getString('saved_arrival_task') ?? '';
      _taskController.text = savedTask;
    } catch (e) {
      print("Error loading saved task: $e");
    }
  }

  @override
  void dispose() {
    _taskController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  // Map par long press se location select karo
  void _onMapLongPress(LatLng point) {
    setState(() {
      _selectedPoint = point;
      _markers = {
        Marker(
          markerId: const MarkerId('selected'),
          position: point,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: const InfoWindow(title: 'Selected Location'),
        ),
      };
    });
  }

  // Current location lo
  Future<void> _getCurrentLocation() async {
    try {
      final permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showSnack('Location permission denied', isError: true);
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final point = LatLng(pos.latitude, pos.longitude);
      _onMapLongPress(point);
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(point, 17),
      );
    } catch (e) {
      _showSnack('Could not get location: $e', isError: true);
    }
  }

  // Region check karo
  Future<void> _checkRegion() async {
    if (_selectedPoint == null) {
      _showSnack('Please select a location on map', isError: true);
      return;
    }

    setState(() {
      _isCheckingRegion = true;
      _regionMessage = null;
    });

    try {
      final result = await TrackingService.checkRegion(
        facultyAccountId: widget.user.id,
        currentLatitude: _selectedPoint!.latitude,
        currentLongitude: _selectedPoint!.longitude,
      );

      setState(() {
        _isInsideRegion = result['isInsideRegion'] as bool;
        _regionMessage = _isInsideRegion == true
            ? '✅ Inside university region'
            : '❌ Outside university region';
        _isCheckingRegion = false;
      });
    } catch (e) {
      setState(() {
        _isCheckingRegion = false;
        _regionMessage = 'Check failed: $e';
      });
    }
  }

  // ══════════════════════════════════════════════════════
  // ✅ SUBMIT TASK — COMPLETE FLOW:
  //    Button: Set Location Task
  //    onTap: () async {
  //      1. SharedPreferences mein task save karo (Persistent)
  //      2. Task ko Backend pe save karna (setFacultyTask)
  //      3. Region check karke trigger confirm karna (checkRegion)
  //      4. Agar Notification trigger ho gayi (Teacher ANDAR hai) →
  //         SharedPreferences clear + text field empty (Auto-Clear)
  //         OB notified and local data cleared.
  //      5. Agar Teacher BAHAR hai →
  //         Task saved. Still outside university,
  //         local data NOT cleared.
  //    }
  // ══════════════════════════════════════════════════════
  Future<void> _submitTask() async {
    // ── Validation ────────────────────────────
    if (_taskController.text.trim().isEmpty) {
      _showSnack('Please enter task description', isError: true);
      return;
    }

    if (_selectedPoint == null) {
      _showSnack('Please select location on map', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // ═══════════════════════════════════════
      // STEP 1: SharedPreferences mein task save karo
      //         (Persistent storage — app band hone par bhi rahega)
      // ═══════════════════════════════════════
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_arrival_task', _taskController.text.trim());

      // ═══════════════════════════════════════
      // STEP 2: Task ko Backend pe save karna
      //         Jo description teacher ne likhi
      // ═══════════════════════════════════════
      await TrackingService.setFacultyTask(
        facultyAccountId: widget.user.id,
        taskType: _selectedType,
        taskDescription: _taskController.text.trim(),
        selectedLatitude: _selectedPoint!.latitude,
        selectedLongitude: _selectedPoint!.longitude,
      );

      // ═══════════════════════════════════════
      // STEP 3: Region check karke trigger confirm karna
      // ═══════════════════════════════════════
      final status = await TrackingService.checkRegion(
        facultyAccountId: widget.user.id,
        currentLatitude: _selectedPoint!.latitude,
        currentLongitude: _selectedPoint!.longitude,
      );

      if (!mounted) return;

      // ═══════════════════════════════════════
      // STEP 4: Condition Check
      // ═══════════════════════════════════════
      if (status['isInsideRegion'] == true) {
        // ✅ Agar Notification trigger ho gayi (Teacher ANDAR hai)
        //    Local storage se task khatam (Auto-Clear)
        await prefs.remove('saved_arrival_task');

        // UI se text gayab
        _taskController.clear();

        if (!mounted) return;
        _showSnack(
          'Task Triggered: OB notified and local data cleared.',
          isError: false,
        );

        print("Task Triggered: OB notified and local data cleared.");

        // Thodi der baad screen close karo
        await Future.delayed(const Duration(milliseconds: 1000));
        if (!mounted) return;
        Navigator.pop(context);
      } else {
        // ❌ Teacher BAHAR hai
        //    Task save ho gaya, local data clear nahi hoga
        if (!mounted) return;
        _showSnack(
          'Task Saved: Still outside university, waiting for entry.',
          isError: false,
        );

        print("Task Saved: Still outside university, local data NOT cleared.");

        // Screen close after short delay
        await Future.delayed(const Duration(milliseconds: 800));
        if (!mounted) return;
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        e.toString().replaceAll('Exception: ', ''),
        isError: true,
      );
      print("Error in Task Flow: $e");
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Type Selector ──────────────
                  _sectionCard(
                    title: 'Task Type',
                    icon: Icons.swap_horiz_rounded,
                    child: _buildTypeSelector(),
                  ),
                  const SizedBox(height: 16),

                  // ── Task Description ───────────
                  _sectionCard(
                    title: 'Task Description',
                    icon: Icons.description_outlined,
                    child: _buildDescriptionField(),
                  ),
                  const SizedBox(height: 16),

                  // ── Map ────────────────────────
                  _sectionCard(
                    title: 'Select Location on Map',
                    icon: Icons.map_outlined,
                    child: _buildMapSection(),
                  ),
                  const SizedBox(height: 16),

                  // ── Region Status ──────────────
                  if (_regionMessage != null) _buildRegionStatus(),

                  const SizedBox(height: 16),

                  // ── Buttons ────────────────────
                  _buildButtons(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Header ─────────────────────────────────────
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
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Set Location Task',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Arrival / Departure task setup',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_on_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // ── Section Card ────────────────────────────────
  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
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
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.primary, size: 16),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // ── Type Selector ───────────────────────────────
  Widget _buildTypeSelector() {
    return Row(
      children: [
        _typeButton('Arrival', Icons.login_rounded),
        const SizedBox(width: 12),
        _typeButton('Departure', Icons.logout_rounded),
      ],
    );
  }

  Widget _typeButton(String type, IconData icon) {
    final isSelected = _selectedType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedType = type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : const Color(0xFFF8FAF9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : AppColors.textGrey,
                size: 24,
              ),
              const SizedBox(height: 6),
              Text(
                type,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.textGrey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Description Field ───────────────────────────
  Widget _buildDescriptionField() {
    final examples = _selectedType == 'Arrival'
        ? 'e.g. Turn on AC, Make coffee'
        : 'e.g. Turn off AC, Shut down PC';

    return TextField(
      controller: _taskController,
      maxLines: 3,
      style: const TextStyle(fontSize: 14, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: examples,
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

  // ── Map Section ─────────────────────────────────
  Widget _buildMapSection() {
    return Column(
      children: [
        // Info text
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, size: 14, color: AppColors.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Long press on map to select location. '
                  'Or use current location button.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ══════════════════════════════════════════════════════
        // ✅ FIX: EagerGestureRecognizer
        // Yeh ek property add karne se map freeze hona
        // bilkul band ho jata hai. SingleChildScrollView
        // aur map ke gestures ek doosre ko block nahi karte.
        // ══════════════════════════════════════════════════════
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 280,
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: _universityCenter,
                zoom: 16,
              ),
              onMapCreated: (ctrl) => _mapController = ctrl,
              onLongPress: _onMapLongPress,
              markers: _markers,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
              mapType: MapType.normal,

              // ✅ GESTURE FIX — yeh 4 lines add karein
              gestureRecognizers: {
                Factory<EagerGestureRecognizer>(
                  () => EagerGestureRecognizer(),
                ),
              },

              // Circle bhi _universityCenter par hi hai
              circles: {
                Circle(
                  circleId: const CircleId('university'),
                  center: _universityCenter,
                  radius: _universityRadius,
                  fillColor: AppColors.primary.withOpacity(0.1),
                  strokeColor: AppColors.primary,
                  strokeWidth: 2,
                ),
              },
            ),
          ),
        ),

        const SizedBox(height: 12),

        if (_selectedPoint != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAF9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on_rounded,
                    size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Lat: ${_selectedPoint!.latitude.toStringAsFixed(6)}'
                    '  |  Lng: ${_selectedPoint!.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),

        // Current location button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _getCurrentLocation,
            icon: const Icon(Icons.my_location_rounded,
                size: 16, color: AppColors.primary),
            label: const Text(
              'Use My Current Location',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),

        const SizedBox(height: 8),

        // Check region button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isCheckingRegion ? null : _checkRegion,
            icon: _isCheckingRegion
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                : const Icon(Icons.radar_rounded,
                    size: 16, color: AppColors.primary),
            label: Text(
              _isCheckingRegion ? 'Checking...' : 'Check University Region',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  // ── Region Status ───────────────────────────────
  Widget _buildRegionStatus() {
    final isInside = _isInsideRegion == true;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isInside ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isInside ? AppColors.statusCompleted : AppColors.error,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isInside ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: isInside ? AppColors.statusCompleted : AppColors.error,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _regionMessage!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isInside ? AppColors.statusCompleted : AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom Buttons ──────────────────────────────
  Widget _buildButtons() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 50,
            child: OutlinedButton(
              onPressed: _isSubmitting ? null : () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submitTask,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Icon(
                      Icons.save_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
              label: Text(
                _isSubmitting ? 'Saving...' : 'Save $_selectedType Task',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.primary.withOpacity(0.6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
*/
// ═════════════════════════════════════════════════════════════════
// YAHAN PAR PURANA "SET LOCATION TASK" SCREEN KA CODE KHATAM HOTA HAI
// ═════════════════════════════════════════════════════════════════