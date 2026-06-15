import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/pi_bridge_service.dart';
import '../theme/bionic_theme.dart';
import '../widgets/glass_card.dart';

class SafeNavigationMap extends StatefulWidget {
  const SafeNavigationMap({super.key});

  @override
  State<SafeNavigationMap> createState() => _SafeNavigationMapState();
}

class _SafeNavigationMapState extends State<SafeNavigationMap> with TickerProviderStateMixin {
  GoogleMapController? _mapController;
  final TextEditingController _startController = TextEditingController();
  final TextEditingController _endController = TextEditingController();
  bool _isFetchingRoutes = false;
  List<String> _safeRouteOptions = [];
  
  // LOCATION & TRACKING
  LatLng _currentPos = const LatLng(33.6844, 73.0479);
  final List<LatLng> _userPath = [];
  StreamSubscription<Position>? _positionStream;
  bool _isAutoFollowing = true;
  
  // MAP LAYERS (FIXED: Removed 'final' so they can be updated)
  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};
  Set<Circle> _circles = {};

  // ANIMATION (SOS PULSE)
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isEmergencyActive = false;

  // ZONES (SIMULATED DATA)
  final List<LatLng> _safeCorridor = [
    const LatLng(33.6844, 73.0479),
    const LatLng(33.6860, 73.0490),
    const LatLng(33.6880, 73.0485),
    const LatLng(33.6900, 73.0500),
  ];

  // SILENT DARK MAP STYLE
  final String _mapStyle = '''
  [
    {
      "elementType": "geometry",
      "stylers": [{"color": "#212121"}]
    },
    {
      "elementType": "labels.icon",
      "stylers": [{"visibility": "off"}]
    },
    {
      "elementType": "labels.text.fill",
      "stylers": [{"color": "#757575"}]
    },
    {
      "elementType": "labels.text.stroke",
      "stylers": [{"color": "#212121"}]
    },
    {
      "featureType": "administrative",
      "elementType": "geometry",
      "stylers": [{"color": "#757575"}]
    },
    {
      "featureType": "poi",
      "elementType": "labels.text.fill",
      "stylers": [{"color": "#757575"}]
    },
    {
      "featureType": "poi",
      "stylers": [{"visibility": "off"}]
    },
    {
      "featureType": "road",
      "elementType": "geometry.fill",
      "stylers": [{"color": "#2c2c2c"}]
    },
    {
      "featureType": "road.highway",
      "elementType": "geometry.fill",
      "stylers": [{"color": "#3c3c3c"}]
    },
    {
      "featureType": "water",
      "elementType": "geometry",
      "stylers": [{"color": "#000000"}]
    }
  ]
  ''';

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initLocationService();
  }

  void _initAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(begin: 10, end: 60).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut)
    );

    _pulseController.addListener(() {
      if (_isEmergencyActive) {
        _updateLayers(); // Redraw circle every frame of animation
      }
    });
  }

  Future<void> _initLocationService() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    // Initial Fix
    Position p = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    _updatePosition(LatLng(p.latitude, p.longitude));

    // Live Stream
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5)
    ).listen((Position p) {
      _updatePosition(LatLng(p.latitude, p.longitude));
    });
  }

  void _updatePosition(LatLng pos) {
    if (!mounted) return;
    setState(() {
      _currentPos = pos;
      _userPath.add(pos);
    });
    
    _updateLayers();

    if (_isAutoFollowing) {
      _mapController?.animateCamera(CameraUpdate.newLatLng(pos));
    }
  }

  void _updateLayers() async {
    final Set<Polyline> lines = {};
    final Set<Circle> circles = {};
    final Set<Marker> markers = {};

    // 1. Safe Corridor (Subtle Green)
    lines.add(Polyline(
      polylineId: const PolylineId("safe"),
      points: _safeCorridor,
      color: const Color(0xFF00D2D3).withOpacity(0.3),
      width: 12,
      startCap: Cap.roundCap,
      endCap: Cap.roundCap,
    ));

    // 2. User Track (Clean Blue)
    lines.add(Polyline(
      polylineId: const PolylineId("path"),
      points: _userPath,
      color: BionicTheme.primary,
      width: 4,
    ));

    // 3. Emergency Pulse (Dynamic Circle)
    if (_isEmergencyActive) {
      circles.add(Circle(
        circleId: const CircleId("pulse"),
        center: _currentPos,
        radius: _pulseAnimation.value,
        fillColor: BionicTheme.danger.withOpacity(0.2),
        strokeColor: BionicTheme.danger.withOpacity(0.5),
        strokeWidth: 1,
      ));
    }

    // 4. Custom Marker
    final icon = await _createCustomMarkerBitmap();
    markers.add(Marker(
      markerId: const MarkerId("me"),
      position: _currentPos,
      icon: icon,
      anchor: const Offset(0.5, 0.5),
      zIndex: 2,
    ));

    if (mounted) {
      setState(() {
        _polylines = lines;
        _circles = circles;
        _markers = markers;
      });
    }
  }

  // Draw custom marker on Canvas
  Future<BitmapDescriptor> _createCustomMarkerBitmap() async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    final Paint paint = Paint()..color = _isEmergencyActive ? BionicTheme.danger : BionicTheme.primary;
    final Paint glowPaint = Paint()..color = (_isEmergencyActive ? BionicTheme.danger : BionicTheme.primary).withOpacity(0.3);
    final Paint borderPaint = Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 3;

    // Glow
    canvas.drawCircle(const Offset(30, 30), 25, glowPaint);
    // Core
    canvas.drawCircle(const Offset(30, 30), 12, paint);
    // Border
    canvas.drawCircle(const Offset(30, 30), 12, borderPaint);

    final ui.Image image = await pictureRecorder.endRecording().toImage(60, 60);
    final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
  }

  void _toggleEmergency() {
    setState(() {
      _isEmergencyActive = !_isEmergencyActive;
      if (_isEmergencyActive) {
        _pulseController.repeat(reverse: true);
      } else {
        _pulseController.stop();
        _pulseController.reset();
      }
      _updateLayers();
    });
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _mapController?.dispose();
    _startController.dispose();
    _endController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _fetchSafeRoutesFromPi() async {
    final start = _startController.text.trim();
    final end = _endController.text.trim();
    if (start.isEmpty || end.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter both start and end points'),
          backgroundColor: BionicTheme.warn,
        ),
      );
      return;
    }

    setState(() {
      _isFetchingRoutes = true;
      _safeRouteOptions = [];
    });

    final routes = await context
        .read<PiBridgeService>()
        .fetchSafeRoutes(start: start, end: end);

    if (!mounted) {
      return;
    }

    setState(() {
      _isFetchingRoutes = false;
      _safeRouteOptions = routes;
    });

    if (routes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No safe routes returned from Pi route planner'),
          backgroundColor: BionicTheme.warn,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;
    final panelColor =
        isDark ? Colors.black.withOpacity(0.68) : Colors.white.withOpacity(0.92);
    final hintColor = BionicTheme.dimText(context);

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _currentPos, zoom: 17),
            onMapCreated: (controller) {
              _mapController = controller;
              controller.setMapStyle(_mapStyle);
            },
            polylines: _polylines,
            circles: _circles,
            markers: _markers,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            onCameraMoveStarted: () => setState(() => _isAutoFollowing = false),
          ),

          // TOP BAR
          Positioned(
            top: 40, left: 16, right: 16,
            child: GlassCard(
              borderRadius: 30,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: panelColor,
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(LucideIcons.arrowLeft, color: textColor),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Text("Tactical Nav", style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                  const Spacer(),
                  if (_isEmergencyActive)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: BionicTheme.danger, borderRadius: BorderRadius.circular(20)),
                      child: const Text("SOS ACTIVE", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ).animate(onPlay: (c) => c.repeat(reverse: true)).fade()
                ],
              ),
            ),
          ),

          Positioned(
            top: 112,
            left: 16,
            right: 16,
            child: GlassCard(
              borderRadius: 20,
              color: panelColor,
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _startController,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Start location',
                      hintStyle: TextStyle(color: hintColor),
                      prefixIcon: const Icon(LucideIcons.mapPin, color: BionicTheme.primary, size: 18),
                      border: InputBorder.none,
                    ),
                  ),
                  Divider(color: hintColor.withOpacity(0.3), height: 1),
                  TextField(
                    controller: _endController,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Destination',
                      hintStyle: TextStyle(color: hintColor),
                      prefixIcon: const Icon(LucideIcons.flag, color: BionicTheme.safe, size: 18),
                      border: InputBorder.none,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BionicTheme.primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _isFetchingRoutes ? null : _fetchSafeRoutesFromPi,
                      icon: _isFetchingRoutes
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(LucideIcons.navigation, size: 16),
                      label: Text(_isFetchingRoutes
                          ? 'Finding safe routes...'
                          : 'Find all safe routes'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // BOTTOM CONTROLS
          Positioned(
            bottom: 30, left: 16, right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_safeRouteOptions.isNotEmpty)
                  GlassCard(
                    borderRadius: 18,
                    color: panelColor,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Possible Safe Routes',
                          style: TextStyle(
                            color: BionicTheme.safe,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ..._safeRouteOptions.asMap().entries.map(
                              (entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '${entry.key + 1}. ${entry.value}',
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 12,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (!_isAutoFollowing)
                      FloatingActionButton(
                        backgroundColor: panelColor,
                        onPressed: () {
                          setState(() => _isAutoFollowing = true);
                          _mapController?.animateCamera(
                            CameraUpdate.newLatLng(_currentPos),
                          );
                        },
                        child: Icon(LucideIcons.crosshair, color: textColor),
                      ).animate().scale(),
                    const Spacer(),
                    FloatingActionButton.extended(
                      backgroundColor:
                          _isEmergencyActive ? Colors.white : BionicTheme.danger,
                      onPressed: _toggleEmergency,
                      icon: Icon(
                        LucideIcons.alertTriangle,
                        color: _isEmergencyActive
                            ? BionicTheme.danger
                            : Colors.white,
                      ),
                      label: Text(
                        _isEmergencyActive ? "CANCEL" : "EMERGENCY",
                        style: TextStyle(
                          color: _isEmergencyActive
                              ? BionicTheme.danger
                              : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}