import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/faculty_service.dart';
import '../../services/ob_presence_service.dart';

// Quick Task Add screen (map based).
// Teacher destination ke 50m circle ke andar hi task add kar sakta hai.
class QuickTaskAddScreen extends StatefulWidget {
  final UserModel user;
  final dynamic alert;

  const QuickTaskAddScreen({
    super.key,
    required this.user,
    required this.alert,
  });

  @override
  State<QuickTaskAddScreen> createState() => _QuickTaskAddScreenState();
}

class _QuickTaskAddScreenState extends State<QuickTaskAddScreen> {
  // 50 meter radius rule.
  static const double _allowedRadiusMeters = 50;

  final TextEditingController _locationNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  LatLng? _destinationCenter; // jahan OB gaya hai (circle center)
  LatLng? _selectedPoint; // teacher ne map par jo point select kiya
  double? _distanceMeters; // selected point se destination ka distance
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _locationNameController.addListener(_refresh);
    _descriptionController.addListener(_refresh);
    _loadDestinationCenter();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _locationNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  int get _officeBoyId => (widget.alert['officeBoyId'] as num?)?.toInt() ?? 0;

  String get _officeBoyName =>
      (widget.alert['officeBoyName'] as String?) ?? 'Office Boy';

  String get _destinationName {
    final name = (widget.alert['destinationName'] as String?)?.trim() ?? '';
    if (name.isEmpty || name.startsWith('Outside (')) {
      return 'Office Boy destination';
    }
    return name;
  }

  // Backend batata hai ke center task ki asal location hai ya OB ki reported pin.
  String get _destinationSource =>
      (widget.alert['destinationSource'] as String?) ?? 'reportedLocation';

  bool get _isActiveTaskCenter => _destinationSource == 'activeTask';

  // Chhota sa confirmation text — teacher ko pata ho circle kis par hai.
  String get _centerLabel => _isActiveTaskCenter
      ? 'Center: $_destinationName (50m circle)'
      : 'Center: $_destinationName (OB reported location)';

  double? get _alertLat => (widget.alert['latitude'] as num?)?.toDouble();
  double? get _alertLng => (widget.alert['longitude'] as num?)?.toDouble();

  bool get _hasRealPoint {
    final lat = _alertLat;
    final lng = _alertLng;
    return lat != null && lng != null && (lat != 0 || lng != 0);
  }

  bool get _isWithin50m =>
      _distanceMeters != null && _distanceMeters! <= _allowedRadiusMeters;

  bool get _canSubmit {
    return !_isSubmitting &&
        !_isLoading &&
        _selectedPoint != null &&
        _locationNameController.text.trim().isNotEmpty &&
        _descriptionController.text.trim().isNotEmpty &&
        _isWithin50m;
  }

  String get _distanceText {
    if (_selectedPoint == null) {
      return 'Map par tap/long-press karke point select karein.';
    }
    if (_distanceMeters == null) {
      return 'Distance calculate nahi ho saka.';
    }
    final meters = _distanceMeters!.round();
    if (_isWithin50m) {
      return 'Distance from $_destinationName: ${meters}m — Within 50m circle';
    }
    return 'Distance from $_destinationName: ${meters}m — Outside 50m circle';
  }

  // Destination ka center nikaalna (circle isi par banega).
  Future<void> _loadDestinationCenter() async {
    LatLng? center;

    // 1) Alert me destination coordinates aaye hon to wahi use karo.
    // Backend ab original task location (jaise tahzeeb bakers) bhejta hai.
    if (_hasRealPoint) {
      center = LatLng(_alertLat!, _alertLng!);
    }

    // 2) Fallback: destination name se Locations table me match karo.
    if (center == null) {
      try {
        final locations = await FacultyService.getLocations();
        final wanted = _destinationName.toLowerCase().trim();
        for (final loc in locations) {
          final name = ((loc['name'] as String?) ?? '').toLowerCase().trim();
          if (name != wanted) continue;
          final lat = (loc['latitude'] as num?)?.toDouble();
          final lng = (loc['longitude'] as num?)?.toDouble();
          if (lat != null && lng != null && (lat != 0 || lng != 0)) {
            center = LatLng(lat, lng);
            break;
          }
        }
      } catch (_) {
        // ignore
      }
    }

    // 3) Last fallback: campus center.
    center ??= const LatLng(
      ObPresenceService.campusLat,
      ObPresenceService.campusLng,
    );

    if (!mounted) return;
    setState(() {
      _destinationCenter = center;
      _isLoading = false;
    });
  }

  // Map tap/long-press par selected point set karo.
  void _onMapTap(LatLng point) {
    _selectPoint(point);
  }

  void _selectPoint(LatLng point) {
    final center = _destinationCenter;
    if (center == null) return;

    // Distance destination (original location) se nikalo.
    final distance = ObPresenceService.distanceMeters(
      point.latitude,
      point.longitude,
      center.latitude,
      center.longitude,
    );

    setState(() {
      _selectedPoint = point;
      _distanceMeters = distance;
    });
  }

  Set<Circle> _buildCircles() {
    final center = _destinationCenter;
    if (center == null) return {};

    // Sirf destination ke gird 50m circle.
    return {
      Circle(
        circleId: const CircleId('destination_50m'),
        center: center,
        radius: _allowedRadiusMeters,
        fillColor: AppColors.primary.withOpacity(0.10),
        strokeColor: AppColors.primary,
        strokeWidth: 2,
      ),
    };
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{};
    final center = _destinationCenter;
    final selected = _selectedPoint;

    // Destination marker (jahan OB gaya hai).
    if (center != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: center,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(title: _destinationName),
        ),
      );
    }

    // Teacher ka selected point.
    if (selected != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('selected_point'),
          position: selected,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            _isWithin50m ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueRed,
          ),
          infoWindow: const InfoWindow(title: 'Selected task location'),
        ),
      );
    }

    return markers;
  }

  Future<void> _submit() async {
    final locationName = _locationNameController.text.trim();
    final description = _descriptionController.text.trim();
    final point = _selectedPoint;

    if (point == null) {
      _showError('Map par location select karein.');
      return;
    }
    if (locationName.isEmpty) {
      _showError('Location name likhein.');
      return;
    }
    if (description.isEmpty) {
      _showError('Task description likhein.');
      return;
    }
    if (!_isWithin50m) {
      _showError('You can only add a task within 50m of $_destinationName.');
      return;
    }
    if (_officeBoyId <= 0) {
      _showError('Office Boy ID missing hai.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // 1) Selected point ko new location ke tor par save karo.
      final createdLocation = await FacultyService.addLocation(
        name: locationName,
        latitude: point.latitude,
        longitude: point.longitude,
      );

      final locationId = (createdLocation['id'] as num).toInt();

      // 2) Us new location ke sath normal task create karo.
      // enforceDestinationRadius=true bhejna zaroori hai taake backend
      // 50m rule sirf Quick Add par lagaye.
      await FacultyService.createTask(
        facultyAccountId: widget.user.id,
        officeBoyAccountId: _officeBoyId,
        locationId: locationId,
        description: description,
        taskMode: 'now',
        enforceDestinationRadius: true,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task added successfully.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      _showError(msg);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final center = _destinationCenter ??
        const LatLng(ObPresenceService.campusLat, ObPresenceService.campusLng);

    final distanceColor = _selectedPoint == null
        ? AppColors.textGrey
        : (_isWithin50m ? AppColors.statusCompleted : AppColors.error);

    final outsideMessage = (!_isWithin50m && _selectedPoint != null)
        ? 'You can only add a task within 50m of $_destinationName.'
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Quick Task Add'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_officeBoyName is going to $_destinationName',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _centerLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Map par tap/long-press karke 50m circle ke andar point select karein.',
                    style: TextStyle(fontSize: 12, color: AppColors.textGrey),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 280,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: center,
                          zoom: 16,
                        ),
                        onTap: _onMapTap,
                        onLongPress: _onMapTap,
                        markers: _buildMarkers(),
                        circles: _buildCircles(),
                        myLocationButtonEnabled: false,
                        zoomControlsEnabled: true,
                        mapToolbarEnabled: false,
                        gestureRecognizers: {
                          Factory<OneSequenceGestureRecognizer>(
                            () => EagerGestureRecognizer(),
                          ),
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: distanceColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: distanceColor.withOpacity(0.35)),
                    ),
                    child: Text(
                      _distanceText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: distanceColor,
                      ),
                    ),
                  ),
                  if (outsideMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      outsideMessage,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    controller: _locationNameController,
                    decoration: const InputDecoration(
                      labelText: 'Location Name (custom)',
                      hintText: 'e.g. Bank Counter / Gate 2 Shop',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descriptionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Task Description',
                      hintText: 'e.g. Bring documents',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _canSubmit ? _submit : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Add Task'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Note: task sirf selected point ke 50m radius ke andar save hoga.',
                    style: TextStyle(fontSize: 11, color: AppColors.textGrey),
                  ),
                ],
              ),
            ),
    );
  }
}
