// screens/booking_tracking_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/parking_spot.dart';
import '../services/parking_service.dart';
import '../services/location_service.dart';
import 'parking_review_screen.dart';

class BookingTrackingScreen extends StatefulWidget {
  final String bookingId;
  final ParkingSpot parkingSpot;
  final String vehicleNumber;
  final String vehicleType;

  const BookingTrackingScreen({
    Key? key,
    required this.bookingId,
    required this.parkingSpot,
    required this.vehicleNumber,
    required this.vehicleType,
  }) : super(key: key);

  @override
  State<BookingTrackingScreen> createState() => _BookingTrackingScreenState();
}

class _BookingTrackingScreenState extends State<BookingTrackingScreen> {
  GoogleMapController? _mapController;
  Position? _currentPosition;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  bool _isTracking = true;
  List<LatLng> _routePoints = [];
  int _eta = 0;
  double _distance = 0.0;
  String _nextInstruction = '';

  // Navigation steps simulation
  final List<Map<String, dynamic>> _navigationSteps = [
    {
      'instruction': 'Head north on Galle Road',
      'distance': 0.5,
      'icon': Icons.north
    },
    {
      'instruction': 'Turn right at Church Street',
      'distance': 0.3,
      'icon': Icons.turn_right
    },
    {
      'instruction': 'Continue straight for 200m',
      'distance': 0.2,
      'icon': Icons.straight
    },
    {
      'instruction': 'Destination on your left',
      'distance': 0.1,
      'icon': Icons.flag
    },
  ];

  int _currentStep = 0;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _startTracking();
    _initializeNavigation();
  }

  void _initializeNavigation() {
    if (_navigationSteps.isNotEmpty) {
      setState(() {
        _nextInstruction = _navigationSteps[0]['instruction'];
        _distance = _navigationSteps[0]['distance'];
        _eta = 8; // Initial ETA
      });
    }

    // Simulate navigation progress
    _navigationTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (_currentStep < _navigationSteps.length - 1) {
        setState(() {
          _currentStep++;
          _nextInstruction = _navigationSteps[_currentStep]['instruction'];
          _distance = _navigationSteps[_currentStep]['distance'];
          _eta = (_eta * 0.8).round(); // Reduce ETA as we progress
        });
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _startTracking() async {
    try {
      final locationService = LocationService();
      _currentPosition = await locationService.getCurrentLocation();

      if (_currentPosition != null) {
        _updateMap();
        _startLocationUpdates();
        _calculateRoute();
      }
    } catch (e) {
      print('Error starting tracking: $e');
    }
  }

  void _startLocationUpdates() {
    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      if (_isTracking) {
        setState(() {
          _currentPosition = position;
        });
        _updateMap();

        // Update in background (don't wait for completion)
        _updateDriverLocation(position);
      }
    });
  }

  Future<void> _updateDriverLocation(Position position) async {
    try {
      final parkingService = context.read<ParkingService>();
      await parkingService.updateDriverLocation(
        widget.bookingId,
        position.latitude,
        position.longitude,
      );
    } catch (e) {
      // Silent fail - this is okay for tracking
      print('Background location update failed: $e');
    }
  }

  void _calculateRoute() {
    if (_currentPosition == null) return;

    // Create a realistic route with multiple points
    setState(() {
      _routePoints = [
        LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        LatLng(_currentPosition!.latitude + 0.001,
            _currentPosition!.longitude + 0.0005),
        LatLng(_currentPosition!.latitude + 0.002,
            _currentPosition!.longitude + 0.001),
        LatLng(_currentPosition!.latitude + 0.003,
            _currentPosition!.longitude + 0.0015),
        LatLng(widget.parkingSpot.latitude, widget.parkingSpot.longitude),
      ];
    });

    _updateMap();
  }

  void _updateMap() {
    if (_currentPosition == null) return;

    final markers = <Marker>{};
    final polylines = <Polyline>{};

    // Current location marker with direction
    markers.add(
      Marker(
        markerId: const MarkerId('current_location'),
        position:
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        rotation: _currentPosition?.heading ?? 0,
        infoWindow: const InfoWindow(title: 'You are here'),
      ),
    );

    // Destination marker
    markers.add(
      Marker(
        markerId: const MarkerId('destination'),
        position:
            LatLng(widget.parkingSpot.latitude, widget.parkingSpot.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: InfoWindow(title: '${widget.parkingSpot.name} - Parking'),
      ),
    );

    // Route polyline
    if (_routePoints.isNotEmpty) {
      polylines.add(
        Polyline(
          polylineId: const PolylineId('navigation_route'),
          color: Colors.green.shade700,
          width: 6,
          points: _routePoints,
        ),
      );
    }

    setState(() {
      _markers = markers;
      _polylines = polylines;
    });

    // Auto-fit map to show entire route
    _fitMapToRoute();
  }

  void _fitMapToRoute() {
    if (_routePoints.length > 1 && _mapController != null) {
      final bounds = _boundsFromLatLngList(_routePoints);
      _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
    }
  }

  LatLngBounds _boundsFromLatLngList(List<LatLng> list) {
    double? x0, x1, y0, y1;
    for (LatLng latLng in list) {
      if (x0 == null) {
        x0 = x1 = latLng.latitude;
        y0 = y1 = latLng.longitude;
      } else {
        if (latLng.latitude > x1!) x1 = latLng.latitude;
        if (latLng.latitude < x0) x0 = latLng.latitude;
        if (latLng.longitude > y1!) y1 = latLng.longitude;
        if (latLng.longitude < y0!) y0 = latLng.longitude;
      }
    }
    return LatLngBounds(
      northeast: LatLng(x1!, y1!),
      southwest: LatLng(x0!, y0!),
    );
  }

  // REAL Google Maps Integration
  Future<void> _openInGoogleMaps() async {
    final String url = _buildGoogleMapsUrl();

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      } else {
        _showMapsError();
      }
    } catch (e) {
      _showMapsError();
    }
  }

  String _buildGoogleMapsUrl() {
    String baseUrl = 'https://www.google.com/maps/dir/?';

    String params = 'api=1&'
        'destination=${widget.parkingSpot.latitude},${widget.parkingSpot.longitude}&'
        'destination_place_id=${widget.parkingSpot.name.replaceAll(' ', '+')}&'
        'travelmode=driving';

    // Add current location if available
    if (_currentPosition != null) {
      params +=
          '&origin=${_currentPosition!.latitude},${_currentPosition!.longitude}';
    }

    return baseUrl + params;
  }

  void _showMapsError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Cannot open Google Maps. Please install Google Maps app.'),
        backgroundColor: Colors.red,
      ),
    );
  }

  // Alternative: Open with device's default map app
  Future<void> _openInDefaultMaps() async {
    final String url = _buildUniversalMapsUrl();

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        _showMapsError();
      }
    } catch (e) {
      _showMapsError();
    }
  }

  String _buildUniversalMapsUrl() {
    return 'https://maps.google.com/?q=${widget.parkingSpot.latitude},${widget.parkingSpot.longitude}';
  }

  void _showMapsOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Open in Maps',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.map, color: Colors.blue),
              title: const Text('Google Maps'),
              subtitle: const Text('Full navigation features'),
              onTap: () {
                Navigator.pop(context);
                _openInGoogleMaps();
              },
            ),
            ListTile(
              leading: const Icon(Icons.navigation, color: Colors.green),
              title: const Text('Default Map App'),
              subtitle: const Text('Open with device default'),
              onTap: () {
                Navigator.pop(context);
                _openInDefaultMaps();
              },
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade700, Colors.blue.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_eta min',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'Estimated arrival',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_distance.toStringAsFixed(1)} km',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'Next turn',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Progress bar
          LinearProgressIndicator(
            value: _currentStep / _navigationSteps.length,
            backgroundColor: Colors.blue.shade400,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildNextInstruction() {
    final currentStepData = _navigationSteps[_currentStep];

    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.orange.shade50,
      child: Row(
        children: [
          Icon(
            currentStepData['icon'] as IconData? ?? Icons.navigation,
            color: Colors.orange.shade700,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _nextInstruction,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'In ${_distance.toStringAsFixed(1)} kilometers',
                  style: TextStyle(
                    color: Colors.orange.shade600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.orange.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '${_currentStep + 1}/${_navigationSteps.length}',
              style: TextStyle(
                color: Colors.orange.shade800,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Navigation'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_isTracking ? Icons.location_on : Icons.location_off),
            onPressed: () {
              setState(() {
                _isTracking = !_isTracking;
              });
            },
            tooltip: _isTracking ? 'Stop Tracking' : 'Start Tracking',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildNavigationHeader(),
          _buildNextInstruction(),

          // Traffic info
          Container(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(Icons.traffic, color: widget.parkingSpot.trafficColor),
                const SizedBox(width: 8),
                Text(
                  widget.parkingSpot.trafficText,
                  style: TextStyle(
                    color: widget.parkingSpot.trafficColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    widget.parkingSpot.bestRoute,
                    style: const TextStyle(color: Colors.grey),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Map
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  onMapCreated: (controller) {
                    _mapController = controller;
                    // Set navigation-friendly map style
                    controller.setMapStyle(_getMapStyle());
                  },
                  initialCameraPosition: CameraPosition(
                    target: _currentPosition != null
                        ? LatLng(_currentPosition!.latitude,
                            _currentPosition!.longitude)
                        : LatLng(widget.parkingSpot.latitude,
                            widget.parkingSpot.longitude),
                    zoom: 15,
                  ),
                  markers: _markers,
                  polylines: _polylines,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  compassEnabled: true,
                  rotateGesturesEnabled: true,
                ),

                // Speed indicator
                if (_currentPosition?.speed != null)
                  Positioned(
                    top: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.speed,
                              size: 16, color: Colors.blue.shade700),
                          const SizedBox(width: 4),
                          Text(
                            '${(_currentPosition!.speed * 3.6).toStringAsFixed(0)} km/h',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Action buttons
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _showMapsOptions,
                    icon: const Icon(Icons.map),
                    label: const Text('Open in Maps'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _arrivedAtSpot,
                    icon: const Icon(Icons.done_all),
                    label: const Text('Arrived'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getMapStyle() {
    return '''
    [
      {
        "featureType": "poi.business",
        "stylers": [{ "visibility": "off" }]
      },
      {
        "featureType": "transit",
        "elementType": "labels.icon",
        "stylers": [{ "visibility": "off" }]
      }
    ]
    ''';
  }

  // UPDATED METHOD - Fixed review flow
  void _arrivedAtSpot() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.celebration, color: Colors.green),
            SizedBox(width: 8),
            Text('Arrived at Destination'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Have you successfully parked your vehicle?'),
            const SizedBox(height: 16),
            Text(
              widget.parkingSpot.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green,
                fontSize: 16,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Still Navigating'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close the dialog
              _completeParkingAndShowReview();
            },
            child: const Text('Yes, Parked'),
          ),
        ],
      ),
    );
  }

  // UPDATED METHOD - Fixed navigation issue
  void _completeParkingAndShowReview() {
    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Parking confirmed! Thank you for using SmartParky.'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );

    // Show review dialog after a short delay - WITHOUT navigating back
    Future.delayed(const Duration(milliseconds: 1000), () {
      _showReviewDialog();
    });
  }

  // UPDATED METHOD - Fixed dialog navigation
  void _showReviewDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // User must interact
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.star, color: Colors.orange),
            SizedBox(width: 8),
            Text('Rate Your Experience'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('How was your parking experience at this location?'),
            const SizedBox(height: 8),
            Text(
              widget.parkingSpot.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your feedback helps other drivers find the best parking spots.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close review dialog
              // Optionally navigate back to dashboard
              Navigator.pop(context); // Close tracking screen
            },
            child: const Text('Maybe Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close review dialog
              _navigateToReviewScreen();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Rate Now'),
          ),
        ],
      ),
    );
  }

  // Navigate to review screen
  void _navigateToReviewScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ParkingReviewScreen(
          parkingSpot: widget.parkingSpot,
          vehicleType: widget.vehicleType,
          vehicleNumber: widget.vehicleNumber,
        ),
      ),
    ).then((_) {
      // After returning from review screen, navigate back to dashboard
      Navigator.pop(context); // Close tracking screen
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _isTracking = false;
    super.dispose();
  }
}