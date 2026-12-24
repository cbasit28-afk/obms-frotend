import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/faculty_service.dart';
import '../../services/ob_presence_service.dart';

// Office Boy "Set Location" (Demo Mode) screen.
//
// Flow:
//   • Office Boy map par long-press (ya "Use my GPS") se apni location chunta hai.
//   • Boundary campus center + 100 m circle hai; point ke andar/bahar hone ka
//     live preview neeche dikhta hai.
//   • "Set Demo Location" par location backend ko Demo mode mein jati hai.
//   • Backend Inside -> Outside transition par hi usi floor ke faculty ko alert
//     bhejta hai (har task start par nahi).
class ObSetLocationScreen extends StatefulWidget {
  final UserModel user;

  const ObSetLocationScreen({super.key, required this.user});

  @override
  State<ObSetLocationScreen> createState() => _ObSetLocationScreenState();
}

class _ObSetLocationScreenState extends State<ObSetLocationScreen> {
  // Campus boundary (backend ke constants ke mutabiq).
  static const LatLng _campusCenter = LatLng(
    ObPresenceService.campusLat,
    ObPresenceService.campusLng,
  );

  GoogleMapController? _mapController;
  LatLng? _selectedPoint;
  bool? _isInside;

  Set<Marker> _markers = {};
  bool _isSubmitting = false;
  bool _isFetchingGps = false;

  final TextEditingController _destinationController = TextEditingController();

  // Preset destinations (Locations table) - chips ke liye.
  List<dynamic> _presetLocations = [];

  @override
  void initState() {
    super.initState();
    _destinationController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadPresets();
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  // Locations table se presets (Quetta cafe, Savour Foods, etc.).
  Future<void> _loadPresets() async {
    try {
      final data = await FacultyService.getLocations();
      if (!mounted) return;
      setState(() => _presetLocations = data);
    } catch (_) {
      // Presets na mile to bhi screen kaam karti rahe.
    }
    await _loadActiveDestination();
  }

  // OB side par sirf university 100m boundary chahiye.
  // Destination/50m circle yahan nahi dikhana.
  Future<void> _loadActiveDestination() async {
    return;
  }

  // Sirf university boundary circle (100 m).
  Set<Circle> get _boundaryCircles => {
        Circle(
          circleId: const CircleId('campus_boundary'),
          center: _campusCenter,
          radius: ObPresenceService.boundaryRadiusMeters,
          fillColor: AppColors.primary.withOpacity(0.08),
          strokeColor: AppColors.primary,
          strokeWidth: 2,
        ),
      };

  // Selected point se university center ka distance.
  double? get _campusDistance {
    final point = _selectedPoint;
    if (point == null) return null;
    return ObPresenceService.distanceMeters(
      point.latitude,
      point.longitude,
      ObPresenceService.campusLat,
      ObPresenceService.campusLng,
    );
  }

  // Map long-press par point select karta hai + inside/outside nikaalta hai.
  void _onMapLongPress(LatLng point) {
    _applyPoint(point);
  }

  void _applyPoint(LatLng point, {bool moveCamera = false}) {
    final inside = ObPresenceService.isInsideCampus(
      point.latitude,
      point.longitude,
    );

    // Bahar ho aur destination khaali ho to nearest preset ka naam bhar do.
    if (!inside && _destinationController.text.trim().isEmpty) {
      final nearest = _nearestPresetName(point);
      if (nearest != null) _destinationController.text = nearest;
    }

    setState(() {
      _selectedPoint = point;
      _isInside = inside;
      _markers = {
        Marker(
          markerId: const MarkerId('ob_demo_location'),
          position: point,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            inside ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueOrange,
          ),
          infoWindow: InfoWindow(
            title: inside ? 'Inside 100m university' : 'Outside 100m university',
            snippet: inside ? 'Inside campus boundary' : 'Outside campus boundary',
          ),
        ),
      };
    });

    if (moveCamera) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(point, 17),
      );
    }
  }

  // Diye gaye point ke 500 m ke andar koi preset ho to uska naam.
  String? _nearestPresetName(LatLng point) {
    String? bestName;
    double bestDistance = double.infinity;

    for (final loc in _presetLocations) {
      final lat = (loc['latitude'] as num?)?.toDouble();
      final lng = (loc['longitude'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;
      if (lat == 0 && lng == 0) continue;

      final d = ObPresenceService.distanceMeters(
        point.latitude,
        point.longitude,
        lat,
        lng,
      );
      if (d < bestDistance) {
        bestDistance = d;
        bestName = loc['name'] as String?;
      }
    }

    return bestDistance <= 500 ? bestName : null;
  }

  // Device ka current GPS point le kar map par set karta hai.
  Future<void> _useCurrentGps() async {
    setState(() => _isFetchingGps = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showSnack('Please turn on phone location (GPS).', isError: true);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showSnack('Location permission denied.', isError: true);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (!mounted) return;
      _applyPoint(
        LatLng(position.latitude, position.longitude),
        moveCamera: true,
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _isFetchingGps = false);
    }
  }

  // Demo location backend ko bhejta hai.
  Future<void> _submitDemoLocation() async {
    if (_selectedPoint == null) {
      _showSnack('Pehle map par long-press karke location select karein.',
          isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final result = await ObPresenceService.reportLocation(
        officeBoyAccountId: widget.user.id,
        latitude: _selectedPoint!.latitude,
        longitude: _selectedPoint!.longitude,
        mode: 'Demo',
        destinationName: _destinationController.text.trim(),
      );

      if (!mounted) return;

      final inside = result['inside'] == true;
      final exitTriggered = result['exitTriggered'] == true;
      final notified = (result['alertedFacultyCount'] as num?)?.toInt() ?? 0;

      if (exitTriggered) {
        _showSnack(
          notified > 0
              ? 'You are outside — $notified faculty notified.'
              : 'You are outside — no faculty found on your floor.',
          isError: false,
        );
      } else if (inside) {
        _showSnack('Inside building — no exit alert sent.', isError: false);
      } else {
        _showSnack('Location updated (already outside).', isError: false);
      }

      Navigator.pop(context, true);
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
            onTap: () => Navigator.pop(context, false),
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
                  'Demo Location',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Long-press on map or use GPS to set your location',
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
              Icons.science_rounded,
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
              circles: _boundaryCircles,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
              mapType: MapType.normal,
              gestureRecognizers: {
                Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer()),
              },
            ),

            // Legend + GPS button
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _legendChip(
                        color: AppColors.primary,
                        label: 'University 100m',
                      ),
                    ],
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _isFetchingGps ? null : _useCurrentGps,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _isFetchingGps
                              ? const SizedBox(
                                  width: 13,
                                  height: 13,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                )
                              : const Icon(
                                  Icons.my_location_rounded,
                                  size: 15,
                                  color: AppColors.primary,
                                ),
                          const SizedBox(width: 6),
                          const Text(
                            'Use my GPS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Hint jab tak point select na ho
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

  // Long-press/GPS selection par sirf university boundary ka status.
  Widget _buildBoundaryStatus() {
    final campusDistance = _campusDistance;
    final campusInside = _isInside == true;

    final campusText = campusDistance == null
        ? 'University: select a point'
        : campusInside
            ? 'University: Inside 100m (${campusDistance.round()}m from center)'
            : 'University: Outside 100m (${campusDistance.round()}m from center)';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(
            Icons.domain_rounded,
            size: 14,
            color: campusInside ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              campusText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: campusInside ? AppColors.success : AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel() {
    final inside = _isInside;
    final statusColor = inside == null
        ? AppColors.textGrey
        : (inside ? AppColors.statusCompleted : AppColors.warning);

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
            // Selected coordinates + inside/outside status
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
                if (inside != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      inside ? 'INSIDE' : 'OUTSIDE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 10),
            _buildBoundaryStatus(),

            const SizedBox(height: 12),

            // Destination (bahar jaane par faculty ko yeh dikhta hai)
            TextField(
              controller: _destinationController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Destination (e.g. Bank, Quetta Tea)',
                hintText: 'Where are you going?',
                prefixIcon: const Icon(Icons.storefront_outlined, size: 19),
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFF5F7F6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            // Preset destination chips (Locations table se)
            if (_presetLocations.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _presetLocations.length > 8
                      ? 8
                      : _presetLocations.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final loc = _presetLocations[index];
                    final name = (loc['name'] as String?) ?? '';
                    final selected = _destinationController.text.trim() == name;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _destinationController.text = name);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppColors.primary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitDemoLocation,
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
                  _isSubmitting ? 'Setting Location...' : 'Set Demo Location',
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
}
