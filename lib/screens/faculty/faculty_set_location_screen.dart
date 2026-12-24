import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/geofence_tracking_service.dart';

// Manual "Set Location" flow:
//   • Teacher map par long-press karke apni current location select karta hai.
//   • Neeche "Set Location" button press karne par lat/lng backend bheje jate hain.
//   • Backend teacher ke active (Pending) geofence tasks ke region/radius se
//     match karke IN / OUT task trigger karta hai; triggered task Office Boy
//     dashboard ke GeoFence tab mein show hota hai.
class FacultySetLocationScreen extends StatefulWidget {
  final UserModel user;
  const FacultySetLocationScreen({super.key, required this.user});

  @override
  State<FacultySetLocationScreen> createState() =>
      _FacultySetLocationScreenState();
}

class _FacultySetLocationScreenState extends State<FacultySetLocationScreen> {
  static const LatLng _campusCenter = LatLng(
    33.6432802348074,
    73.07899793114673,
  );

  GoogleMapController? _mapController;
  LatLng? _selectedPoint;
  Set<Marker> _markers = {};
  Set<Circle> _circles = {};

  List<dynamic> _activeTasks = [];
  bool _isLoadingTasks = true;
  bool _isSubmitting = false;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _loadActiveTasks();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  // Teacher ke active geofence tasks load karke map par region circles draw karta hai.
  Future<void> _loadActiveTasks({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() => _isLoadingTasks = true);
    }
    try {
      final data = await GeofenceTrackingService.getFacultyTasks(
        widget.user.id,
      );
      final active = data
          .where((t) => (t['status'] as String?) == 'Pending')
          .toList();

      final circles = <Circle>{};
      for (var i = 0; i < active.length; i++) {
        final task = active[i];
        final lat = (task['selectedLatitude'] as num?)?.toDouble();
        final lng = (task['selectedLongitude'] as num?)?.toDouble();
        if (lat == null || lng == null) continue;

        final radius = (task['radiusMeters'] as num?)?.toDouble() ?? 300;
        final isIn = (task['triggerType'] as String?) == 'IN';
        final color = isIn ? AppColors.statusCompleted : AppColors.warning;

        circles.add(
          Circle(
            circleId: CircleId('geofence_${task['id']}_$i'),
            center: LatLng(lat, lng),
            radius: radius,
            fillColor: color.withOpacity(0.12),
            strokeColor: color,
            strokeWidth: 2,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _activeTasks = active;
        _circles = circles;
        _isLoadingTasks = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingTasks = false);
    }
  }

  // Map long-press par selected point + marker set karta hai.
  void _onMapLongPress(LatLng point) {
    setState(() {
      _selectedPoint = point;
      _result = null;
      _markers = {
        Marker(
          markerId: const MarkerId('selected_location'),
          position: point,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: const InfoWindow(title: 'Your Location'),
        ),
      };
    });
  }

  // Selected lat/lng backend ko bhejta hai aur matching result dikhata hai.
  Future<void> _setLocation() async {
    if (_selectedPoint == null) {
      _showSnack(
        'Pehle map par long-press karke location select karein.',
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final result = await GeofenceTrackingService.setManualLocation(
        facultyAccountId: widget.user.id,
        latitude: _selectedPoint!.latitude,
        longitude: _selectedPoint!.longitude,
      );

      if (!mounted) return;
      setState(() => _result = result);

      final count = (result['triggeredCount'] as num?)?.toInt() ?? 0;
      final active = (result['activeTasks'] as num?)?.toInt() ?? 0;
      if (count > 0) {
        _showSnack('$count geofence task(s) triggered!', isError: false);
      } else if (active == 0) {
        _showSnack('Koi active geofence task nahi hai.', isError: true);
      } else {
        _showSnack(
          'Location set. Koi geofence task trigger nahi hua.',
          isError: false,
        );
      }

      await _loadActiveTasks(silent: true);
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(child: _buildMapArea()),
          _buildBottomPanel(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 22),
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
                  'Set Location',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Long-press on map to pick your current location',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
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
              Icons.my_location_rounded,
              color: Colors.white,
              size: 19,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapArea() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: _campusCenter,
                zoom: 16,
              ),
              onMapCreated: (controller) => _mapController = controller,
              onLongPress: _onMapLongPress,
              markers: _markers,
              circles: _circles,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
              mapType: MapType.normal,
              gestureRecognizers: {
                Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer()),
              },
            ),

            // Legend + active regions count
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  _legendChip(
                    color: AppColors.statusCompleted,
                    label: 'IN region',
                  ),
                  const SizedBox(width: 8),
                  _legendChip(color: AppColors.warning, label: 'OUT region'),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Text(
                      _isLoadingTasks
                          ? 'Loading...'
                          : '${_activeTasks.length} active',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Hint jab tak location select na ho
            if (_selectedPoint == null)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.touch_app_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Long-press on the map to drop a pin',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _legendChip({required Color color, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 6),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel() {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_result != null) ...[
              _buildResultCard(),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                const Icon(
                  Icons.place_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _selectedPoint == null
                        ? 'No location selected yet'
                        : 'Lat: ${_selectedPoint!.latitude.toStringAsFixed(6)}'
                              '  |  Lng: ${_selectedPoint!.longitude.toStringAsFixed(6)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _selectedPoint == null
                          ? AppColors.textGrey
                          : AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _setLocation,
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
                        Icons.location_on_rounded,
                        size: 19,
                        color: Colors.white,
                      ),
                label: Text(
                  _isSubmitting ? 'Setting Location...' : 'Set Location',
                  style: const TextStyle(
                    fontSize: 15,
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
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Backend response ke mutabiq triggered / no-match result card.
  Widget _buildResultCard() {
    final result = _result!;
    final count = (result['triggeredCount'] as num?)?.toInt() ?? 0;
    final active = (result['activeTasks'] as num?)?.toInt() ?? 0;
    // Backend "triggered" field ek bool hai — triggered tasks ki list
    // "tasks" key ke andar aati hai. Pehle galti se bool ko list cast
    // kiya ja raha tha, jis se red screen error aata tha.
    final triggeredList = result['tasks'];
    final triggered = triggeredList is List ? triggeredList : <dynamic>[];
    final isSuccess = count > 0;

    final color = isSuccess ? AppColors.statusCompleted : AppColors.warning;
    final bg = isSuccess ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0);
    final icon = isSuccess
        ? Icons.check_circle_rounded
        : Icons.info_outline_rounded;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isSuccess
                      ? '$count geofence task${count == 1 ? '' : 's'} triggered'
                      : (active == 0
                            ? 'No active geofence tasks'
                            : 'No task matched this location'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          if (triggered.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...triggered.map((t) => _buildTriggeredRow(t)),
          ] else if (active > 0) ...[
            const SizedBox(height: 4),
            const Text(
              'Selected location kisi active region ki trigger condition '
              'se match nahi hui.',
              style: TextStyle(fontSize: 11, color: AppColors.textGrey),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTriggeredRow(dynamic task) {
    final triggerType = task['triggerType'] as String? ?? 'IN';
    final isIn = triggerType == 'IN';
    final desc = task['taskDescription'] as String? ?? 'Geofence task';
    final obName = task['officeBoyName'] as String?;
    final distance = (task['distanceMeters'] as num?)?.toDouble();

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: isIn ? AppColors.statusCompleted : AppColors.warning,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              triggerType,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                if (obName != null || distance != null)
                  Text(
                    [
                      ?obName,
                      if (distance != null)
                        '${distance.toStringAsFixed(0)}m from region center',
                    ].join(' • '),
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textGrey,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
