// screens/parking_map_screen.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/location_service.dart';
import '../models/parking_spot.dart';
import '../services/parking_service.dart';
import '../services/review_service.dart';
import '../models/review.dart';
import '../services/profile_service.dart'; // ADD THIS IMPORT
import 'booking_screen.dart';
import 'booking_tracking_screen.dart';
import 'parking_reviews_list_screen.dart';

class ParkingMapScreen extends StatefulWidget {
  final String vehicleType;
  final String vehicleNumber;

  const ParkingMapScreen({
    Key? key,
    required this.vehicleType,
    required this.vehicleNumber,
  }) : super(key: key);

  @override
  State<ParkingMapScreen> createState() => _ParkingMapScreenState();
}

class _ParkingMapScreenState extends State<ParkingMapScreen> {
  GoogleMapController? _mapController;
  Position? _currentPosition;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  bool _isLoading = true;
  List<ParkingSpot> _nearbySpots = [];

  // Map styling for better UI
  final String _mapStyle = '''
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

  @override
  void initState() {
    super.initState();
    _initializeMap();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _markers.clear();
    _polylines.clear();
    super.dispose();
  }

  Future<void> _initializeMap() async {
    try {
      final locationService = LocationService();
      final position = await locationService.getCurrentLocation();

      if (position != null) {
        setState(() {
          _currentPosition = position;
        });

        // Load nearby parking spots
        await _loadNearbyParkingSpots(position.latitude, position.longitude);

        // Add markers
        _addMarkers();
      }
    } catch (e) {
      print('Error initializing map: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadNearbyParkingSpots(double lat, double lng) async {
    try {
      final parkingService = context.read<ParkingService>();
      _nearbySpots =
          await parkingService.getNearbyParkingSpots(lat, lng, 2000.0);
      print('Found ${_nearbySpots.length} nearby parking spots');
    } catch (e) {
      print('Error loading nearby spots: $e');
      final parkingService = context.read<ParkingService>();
      final allSpots = await parkingService.getAllParkingSpotsOnce();
      _nearbySpots = allSpots.where((spot) => !spot.isOccupied).toList();
    }
  }

  void _addMarkers() {
    final markers = <Marker>{};

    // Add current location marker
    if (_currentPosition != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('current_location'),
          position: LatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(
            title: 'Your Location',
            snippet: 'You are here',
          ),
        ),
      );
    }

    // Add parking spot markers - LIMIT to prevent memory issues
    int markerCount = 0;
    for (final spot in _nearbySpots) {
      if (spot.latitude != 0.0 && spot.longitude != 0.0 && markerCount < 20) {
        // Limit to 20 markers
        markers.add(
          Marker(
            markerId: MarkerId('parking_spot_${spot.id}'),
            position: LatLng(spot.latitude, spot.longitude),
            icon: BitmapDescriptor.defaultMarkerWithHue(spot.isOccupied
                ? BitmapDescriptor.hueRed
                : BitmapDescriptor.hueGreen),
            infoWindow: InfoWindow(
              title: spot.name,
              snippet: spot.isOccupied
                  ? 'Occupied'
                  : 'Available - ${spot.estimatedTravelTime} min',
            ),
            onTap: () => _showSpotDetails(spot),
          ),
        );
        markerCount++;
      }
    }

    setState(() {
      _markers = markers;
    });
  }

  void _clearPolylines() {
    setState(() {
      _polylines.clear();
    });
  }

  void _addRoutePolyline(ParkingSpot spot) {
    if (_currentPosition == null) return;

    final polylines = <Polyline>{};

    polylines.add(
      Polyline(
        polylineId: PolylineId('route_${spot.id}'),
        color: _getRouteColor(spot.trafficCondition),
        width: 4,
        points: [
          LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          LatLng(spot.latitude, spot.longitude),
        ],
      ),
    );

    setState(() {
      _polylines = polylines;
    });
  }

  Color _getRouteColor(String trafficCondition) {
    switch (trafficCondition) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  void _showSpotDetails(ParkingSpot spot) {
    _addRoutePolyline(spot);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildEnhancedSpotDetails(spot),
    ).then((_) {
      // Clear polyline when bottom sheet is closed
      _clearPolylines();
    });
  }

  // UPDATED METHOD - Now includes reviews section
  Widget _buildEnhancedSpotDetails(ParkingSpot spot) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Section
            Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
                image: spot.imageUrl.isNotEmpty
                    ? DecorationImage(
                        image: NetworkImage(spot.imageUrl),
                        fit: BoxFit.cover,
                      )
                    : null,
                color: spot.imageUrl.isEmpty ? Colors.grey.shade200 : null,
              ),
              child: spot.imageUrl.isEmpty
                  ? const Center(
                      child: Icon(Icons.local_parking,
                          size: 64, color: Colors.grey),
                    )
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with Name and Status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          spot.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: spot.isOccupied
                              ? Colors.red.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: spot.isOccupied ? Colors.red : Colors.green,
                          ),
                        ),
                        child: Text(
                          spot.isOccupied ? 'OCCUPIED' : 'AVAILABLE',
                          style: TextStyle(
                            color: spot.isOccupied ? Colors.red : Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Location
                  Row(
                    children: [
                      Icon(Icons.location_on,
                          size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          spot.location,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Traffic and ETA Information
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.timer,
                            size: 20, color: Colors.orange.shade700),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${spot.estimatedTravelTime} min drive',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange.shade800,
                                ),
                              ),
                              Text(
                                spot.bestRoute,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange.shade700,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getTrafficColor(spot.trafficCondition)
                                .withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _getTrafficText(spot.trafficCondition),
                            style: TextStyle(
                              color: _getTrafficColor(spot.trafficCondition),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Rating and Price Row
                  Row(
                    children: [
                      // Rating
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.star,
                                size: 18, color: Colors.orange.shade600),
                            const SizedBox(width: 6),
                            Text(
                              '${spot.rating} (${spot.totalReviews})',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Price
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.attach_money,
                                size: 18, color: Colors.blue.shade600),
                            const SizedBox(width: 6),
                            Text(
                              'LKR ${spot.pricePerHour.toInt()}/hour',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // NEW: Reviews Section
                  Row(
                    children: [
                      Icon(Icons.reviews, 
                          size: 20, color: Colors.purple.shade600),
                      const SizedBox(width: 8),
                      Text(
                        'Reviews',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple.shade600,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _navigateToReviewsScreen(spot);
                        },
                        child: Row(
                          children: [
                            Text('View All (${spot.totalReviews})'),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward_ios, size: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // UPDATED: Recent Reviews Preview with Profile Pictures
                  _buildRecentReviewsPreview(spot),
                  const SizedBox(height: 16),

                  // Operating Hours
                  Row(
                    children: [
                      Icon(Icons.access_time,
                          size: 20, color: Colors.grey.shade600),
                      const SizedBox(width: 12),
                      Text(
                        '${spot.openTime} - ${spot.closeTime}',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Features
                  if (spot.features.isNotEmpty) ...[
                    const Text(
                      'Features:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: spot.features.map((feature) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Text(
                            feature,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.green.shade800,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Vehicle Info
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _getVehicleIcon(),
                          size: 24,
                          color: Colors.blue.shade700,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.vehicleType.toUpperCase()} Vehicle',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade800,
                                ),
                              ),
                              Text(
                                'Plate: ${widget.vehicleNumber}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _navigateToBookingScreen(spot);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.blue,
                            side: const BorderSide(color: Colors.blue),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'View Details',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: spot.isOccupied
                              ? null
                              : () => _reserveWithNavigation(spot),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                spot.isOccupied ? Colors.grey : Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            spot.isOccupied ? 'Occupied' : 'Navigate',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // UPDATED METHOD: Build recent reviews preview WITH profile pictures
  Widget _buildRecentReviewsPreview(ParkingSpot spot) {
    return StreamBuilder<List<ParkingReview>>(
      stream: context.read<ReviewService>().getReviewsForSpot(spot.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final reviews = snapshot.data ?? [];
        final recentReviews = reviews.take(2).toList();

        if (recentReviews.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Text(
                'No reviews yet. Be the first to review!',
                style: TextStyle(
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          );
        }

        return Column(
          children: recentReviews.map((review) => FutureBuilder<File?>(
            future: _getUserProfilePicture(review.userId),
            builder: (context, profileSnapshot) {
              final profileImage = profileSnapshot.data;
              final isLoading = profileSnapshot.connectionState == ConnectionState.waiting;
              
              final userInitial = review.userName.isNotEmpty 
                  ? review.userName[0].toUpperCase()
                  : 'U';

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Profile Picture with loading state
                          isLoading
                              ? Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.grey.shade300,
                                  ),
                                  child: const Center(
                                    child: SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  ),
                                )
                              : profileImage != null
                                  ? Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        image: DecorationImage(
                                          image: FileImage(profileImage),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _getUserAvatarColor(review.userName),
                                      ),
                                      child: Center(
                                        child: Text(
                                          userInitial,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              review.userName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                review.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(Icons.star, size: 16, color: Colors.orange),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (review.comment.isNotEmpty)
                        Text(
                          review.comment.length > 80 
                              ? '${review.comment.substring(0, 80)}...' 
                              : review.comment,
                          style: const TextStyle(fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(review.createdAt),
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          )).toList(),
        );
      },
    );
  }

  // NEW: Helper method to get user profile picture
  Future<File?> _getUserProfilePicture(String userId) async {
    try {
      // For now, we'll only show the current user's profile picture
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && currentUser.uid == userId) {
        final profileService = context.read<ProfileService>();
        return await profileService.getProfilePicture();
      }
      return null;
    } catch (e) {
      print('Error getting profile picture for user $userId: $e');
      return null;
    }
  }

  // Format date for display
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Color _getUserAvatarColor(String userName) {
    final colors = [
      Colors.blue.shade600,
      Colors.green.shade600,
      Colors.orange.shade600,
      Colors.purple.shade600,
      Colors.red.shade600,
      Colors.teal.shade600,
    ];
    
    final index = userName.isNotEmpty 
        ? userName.codeUnits.reduce((a, b) => a + b) % colors.length
        : 0;
    
    return colors[index];
  }

  // Navigate to reviews screen
  void _navigateToReviewsScreen(ParkingSpot spot) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ParkingReviewsListScreen(
          parkingSpot: spot,
        ),
      ),
    );
  }

  Color _getTrafficColor(String trafficCondition) {
    switch (trafficCondition) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.red;
      default:
        return Colors.green;
    }
  }

  String _getTrafficText(String trafficCondition) {
    switch (trafficCondition) {
      case 'low':
        return 'Light Traffic';
      case 'medium':
        return 'Moderate Traffic';
      case 'high':
        return 'Heavy Traffic';
      default:
        return 'Light Traffic';
    }
  }

  void _navigateToBookingScreen(ParkingSpot spot) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookingScreen(
          spot: spot,
          vehicleType: widget.vehicleType,
          vehicleNumber: widget.vehicleNumber,
        ),
      ),
    );
  }

  Future<void> _reserveWithNavigation(ParkingSpot spot) async {
    try {
      final parkingService = context.read<ParkingService>();
      final user = FirebaseAuth.instance.currentUser;

      if (user != null && _currentPosition != null) {
        // Reserve with navigation data
        final bookingResult =
            await parkingService.reserveParkingSpotWithTracking(
          spot.id,
          user.uid,
          widget.vehicleNumber,
          widget.vehicleType,
          _currentPosition!.latitude,
          _currentPosition!.longitude,
        );

        if (bookingResult['success'] == true) {
          Navigator.pop(context); // Close bottom sheet

          // Navigate directly to tracking screen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => BookingTrackingScreen(
                bookingId: bookingResult['bookingId'],
                parkingSpot: spot,
                vehicleNumber: widget.vehicleNumber,
                vehicleType: widget.vehicleType,
              ),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login to reserve a parking spot'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error reserving spot: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to reserve spot: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  IconData _getVehicleIcon() {
    switch (widget.vehicleType.toLowerCase()) {
      case 'car':
        return Icons.directions_car;
      case 'bike':
        return Icons.motorcycle;
      case 'bus':
        return Icons.directions_bus;
      default:
        return Icons.directions_car;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Find Parking Spots'),
          backgroundColor: const Color(0xFF008000),
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_currentPosition == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Find Parking Spots'),
          backgroundColor: const Color(0xFF008000),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_off, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'Unable to get your location',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _initializeMap,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Find Parking Spots'),
          backgroundColor: const Color(0xFF008000),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('Please login to view parking spots'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Parking Spots'),
        backgroundColor: const Color(0xFF008000),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _initializeMap,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.traffic),
            onPressed: _showTrafficInfo,
            tooltip: 'Traffic Info',
          ),
        ],
      ),
      body: StreamBuilder<List<ParkingSpot>>(
        stream: context.read<ParkingService>().getParkingSpotsStream(
              _currentPosition!.latitude,
              _currentPosition!.longitude,
              100000.0, // 100km radius for wider coverage
            ),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _initializeMap,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          // Update _nearbySpots for use in other parts of the screen
          if (snapshot.hasData) {
            _nearbySpots = snapshot.data!;
          }

          final spots = snapshot.data ?? [];
          
          // Rebuild markers with current spots
          _markers.clear();
          if (_currentPosition != null) {
            _markers.add(
              Marker(
                markerId: const MarkerId('current_location'),
                position: LatLng(
                  _currentPosition!.latitude,
                  _currentPosition!.longitude,
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
                infoWindow: const InfoWindow(
                  title: 'Your Location',
                  snippet: 'You are here',
                ),
              ),
            );
          }

          int markerCount = 0;
          for (final spot in spots) {
            if (spot.latitude != 0.0 && spot.longitude != 0.0 && markerCount < 50) {
              _markers.add(
                Marker(
                  markerId: MarkerId('parking_spot_${spot.id}'),
                  position: LatLng(spot.latitude, spot.longitude),
                  icon: BitmapDescriptor.defaultMarkerWithHue(spot.isOccupied
                      ? BitmapDescriptor.hueRed
                      : BitmapDescriptor.hueGreen),
                  infoWindow: InfoWindow(
                    title: spot.name,
                    snippet: spot.isOccupied
                        ? 'Occupied'
                        : 'Available - ${spot.estimatedTravelTime} min',
                  ),
                  onTap: () => _showSpotDetails(spot),
                ),
              );
              markerCount++;
            }
          }

          return _buildMap();
        },
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  void _showTrafficInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Traffic Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTrafficLegend('Light Traffic', Colors.green, 'Fast movement'),
            _buildTrafficLegend(
                'Moderate Traffic', Colors.orange, 'Slow movement'),
            _buildTrafficLegend(
                'Heavy Traffic', Colors.red, 'Very slow movement'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildTrafficLegend(String title, Color color, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap() {
    if (_currentPosition == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Unable to get your location',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _initializeMap,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    return GoogleMap(
      onMapCreated: (controller) {
        _mapController = controller;
        _mapController!.setMapStyle(_mapStyle);
      },
      initialCameraPosition: CameraPosition(
        target: LatLng(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
        ),
        zoom: 15,
      ),
      markers: _markers,
      polylines: _polylines,
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      compassEnabled: true,
      zoomControlsEnabled: false,
      onTap: (LatLng position) {
        // Clear selection when tapping on map
        _clearPolylines();
      },
    );
  }

  Widget _buildFloatingActionButton() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        FloatingActionButton(
          heroTag: 'location_fab',
          onPressed: _goToCurrentLocation,
          backgroundColor: const Color(0xFF008000),
          foregroundColor: Colors.white,
          child: const Icon(Icons.my_location),
        ),
        const SizedBox(height: 16),
        if (_nearbySpots.isNotEmpty)
          FloatingActionButton.extended(
            heroTag: 'list_fab',
            onPressed: _showListview,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.list),
            label: const Text('List View'),
          ),
      ],
    );
  }

  void _goToCurrentLocation() {
    if (_mapController != null && _currentPosition != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLng(
          LatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
        ),
      );
    }
  }

  void _showListview() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _buildListviewSheet(),
    );
  }

  Widget _buildListviewSheet() {
    final availableSpots =
        _nearbySpots.where((spot) => !spot.isOccupied).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Text(
            'Available Parking Spots',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${availableSpots.length} spots found near you',
            style: TextStyle(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: availableSpots.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_parking, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No available parking spots found',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: availableSpots.length,
                    itemBuilder: (context, index) {
                      final spot = availableSpots[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.green),
                            ),
                            child: const Icon(
                              Icons.local_parking,
                              color: Colors.green,
                              size: 24,
                            ),
                          ),
                          title: Text(
                            spot.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(spot.location),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.timer,
                                      size: 14, color: Colors.blue.shade600),
                                  const SizedBox(width: 4),
                                  Text('${spot.estimatedTravelTime} min'),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: _getTrafficColor(
                                          spot.trafficCondition),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _getTrafficText(spot.trafficCondition),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _getTrafficColor(
                                          spot.trafficCondition),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.star,
                                      size: 14, color: Colors.orange.shade600),
                                  const SizedBox(width: 4),
                                  Text('${spot.rating}'),
                                  const SizedBox(width: 8),
                                  Icon(Icons.attach_money,
                                      size: 14, color: Colors.green.shade600),
                                  const SizedBox(width: 4),
                                  Text('LKR ${spot.pricePerHour.toInt()}/hr'),
                                ],
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right,
                              color: Colors.grey),
                          onTap: () {
                            Navigator.pop(context);
                            _showSpotDetails(spot);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}