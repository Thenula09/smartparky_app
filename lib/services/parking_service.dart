import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'dart:math';

import 'package:smartparky_app/models/parking_spot.dart';

class ParkingService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Add this method - Simple reservation without tracking
  Future<void> reserveParkingSpot(String spotId, String userId,
      String vehicleNumber, String vehicleType) async {
    try {
      // For dummy spots, we'll just update locally
      print('Reserving spot $spotId for user $userId');
      print('Vehicle: $vehicleType - $vehicleNumber');

      // If it's a dummy spot, we can't update Firebase, so just show success
      if (spotId.startsWith('spot_')) {
        // This is a dummy spot - just proceed with reservation
        await Future.delayed(
            const Duration(milliseconds: 500)); // Simulate API call
        notifyListeners();
        return;
      }

      // Real Firebase update for actual spots
      await _firestore.collection('parking_spots').doc(spotId).update({
        'isOccupied': true,
        'occupiedBy': userId,
        'occupiedAt': FieldValue.serverTimestamp(),
        'vehicleNumber': vehicleNumber,
        'vehicleType': vehicleType,
      });

      await _firestore.collection('driver_parking').add({
        'driverId': userId,
        'parkingSpotId': spotId,
        'vehicleNumber': vehicleNumber,
        'vehicleType': vehicleType,
        'status': 'reserved',
        'reservedAt': FieldValue.serverTimestamp(),
        'location': 'Parking Spot',
      });

      notifyListeners();
    } catch (e) {
      throw Exception('Failed to reserve parking spot: $e');
    }
  }

  // Enhanced booking with tracking (already exists but adding for completeness)
  Future<Map<String, dynamic>> reserveParkingSpotWithTracking(
    String spotId,
    String userId,
    String vehicleNumber,
    String vehicleType,
    double userLat,
    double userLng,
  ) async {
    try {
      // Get spot details
      final spot = await getParkingSpotById(spotId);
      if (spot == null) {
        throw Exception('Parking spot not found');
      }

      // Calculate route and traffic
      final routeData =
          _calculateRouteData(userLat, userLng, spot.latitude, spot.longitude);

      // Extract owner ID from parkingSpotId
      // Format: {ownerId}_{vehicleType}_{slotNumber}
      // Example: JAphT1UpVfPD4pTB2acDGxMvQuy1_CAR_001
      String? ownerId;
      if (spotId.contains('_')) {
        final parts = spotId.split('_');
        if (parts.length >= 3) {
          ownerId = parts[0]; // First part is owner ID
        }
      }

      // Get driver name from users collection
      String driverName = 'Unknown Driver';
      try {
        final driverDoc =
            await _firestore.collection('users').doc(userId).get();
        if (driverDoc.exists) {
          final driverData = driverDoc.data();
          driverName = driverData?['name'] ??
              driverData?['fullName'] ??
              'Unknown Driver';
        }
      } catch (e) {
        print('⚠️ Failed to fetch driver name: $e');
      }

      // Create booking record with tracking info
      final bookingData = {
        'driverId': userId,
        'driverName': driverName, // Add driver name for notifications
        'ownerId': ownerId, // Add owner ID for filtering
        'parkingSpotId': spotId,
        'vehicleNumber': vehicleNumber,
        'vehicleType': vehicleType,
        'status': 'reserved',
        'reservedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(), // For sorting
        'userLocation': {'lat': userLat, 'lng': userLng},
        'spotLocation': {'lat': spot.latitude, 'lng': spot.longitude},
        'estimatedArrival': routeData['eta'],
        'trafficCondition': routeData['traffic'],
        'bestRoute': routeData['route'],
        'distance': routeData['distance'],
      };

      final bookingRef =
          await _firestore.collection('driver_bookings').add(bookingData);

      // Update spot occupancy
      if (!spotId.startsWith('spot_')) {
        await _firestore.collection('parking_spots').doc(spotId).update({
          'isOccupied': true,
          'occupiedBy': userId,
          'occupiedAt': FieldValue.serverTimestamp(),
          'vehicleNumber': vehicleNumber,
          'vehicleType': vehicleType,
        });
      }

      notifyListeners();

      return {
        'success': true,
        'bookingId': bookingRef.id,
        'eta': routeData['eta'],
        'traffic': routeData['traffic'],
        'route': routeData['route'],
        'distance': routeData['distance'],
      };
    } catch (e) {
      throw Exception('Failed to reserve parking spot: $e');
    }
  }

  // Calculate route data for navigation
  Map<String, dynamic> _calculateRouteData(
      double startLat, double startLng, double endLat, double endLng) {
    final distance = _calculateDistance(startLat, startLng, endLat, endLng);
    final random = Random();

    // Traffic simulation
    final trafficConditions = ['low', 'medium', 'high'];
    final traffic = trafficConditions[random.nextInt(3)];

    // ETA calculation based on distance and traffic
    double baseSpeed = 30.0; // km/h
    switch (traffic) {
      case 'low':
        baseSpeed = 40.0;
        break;
      case 'medium':
        baseSpeed = 25.0;
        break;
      case 'high':
        baseSpeed = 15.0;
        break;
    }

    final eta = ((distance / 1000) / baseSpeed * 60).round();

    // Route options
    final routes = [
      'Take Galle Road straight to destination',
      'Use Marine Drive for scenic route',
      'Via Colombo Road - Main highway',
      'Through city center - Multiple lanes',
    ];

    return {
      'eta': max(eta, 5), // Minimum 5 minutes
      'traffic': traffic,
      'route': routes[random.nextInt(routes.length)],
      'distance': (distance / 1000).toStringAsFixed(1),
    };
  }

  // Distance calculation helper
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371000;
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);
    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRadians(double degrees) => degrees * pi / 180;

  // Get parking spot by ID
  Future<ParkingSpot?> getParkingSpotById(String spotId) async {
    try {
      if (spotId.startsWith('spot_')) {
        final spots = _createEnhancedParkingSpots(6.026065, 80.731097);
        return spots.firstWhere((spot) => spot.id == spotId);
      }
      final doc =
          await _firestore.collection('parking_spots').doc(spotId).get();
      return doc.exists ? ParkingSpot.fromFirestore(doc.data()!, doc.id) : null;
    } catch (e) {
      return null;
    }
  }

  // Create enhanced parking spots with traffic data and owner/slot info
  List<ParkingSpot> _createEnhancedParkingSpots(
      double centerLat, double centerLng) {
    return [
      ParkingSpot(
        id: 'spot_1',
        name: 'Wagachchi Parking',
        isOccupied: false,
        location: '62/1, owilana road, Beliatta',
        latitude: 6.0265,
        longitude: 80.7315,
        ownerId: 'owner_001', // NEW: Owner ID
        slotId: 'slot_A1',    // NEW: Slot ID
        pricePerHour: 150.0,
        rating: 4.5,
        totalReviews: 127,
        openTime: '06:00',
        closeTime: '22:00',
        imageUrl:
            'https://www.freepik.com/free-photo/empty-parking-lot-parking-lane-outdoor-public-park_1243323.htm#fromView=keyword&page=1&position=3&uuid=ef38bc55-e22d-45aa-8d56-fc590e950b45&query=Ample+parking+spaces',
        features: ['Security', 'CCTV', 'Well Lit', '24/7 Access'],
        estimatedTravelTime: 8,
        trafficCondition: 'low',
        bestRoute: 'Via Church Street - Direct route',
      ),
      ParkingSpot(
        id: 'spot_2',
        name: 'Wanniarachchi Parking',
        isOccupied: false,
        location: '62/2, Owilana Road, Beliatta',
        latitude: 6.0255,
        longitude: 80.7305,
        ownerId: 'owner_002', // NEW: Owner ID
        slotId: 'slot_B2',    // NEW: Slot ID
        pricePerHour: 120.0,
        rating: 4.2,
        totalReviews: 89,
        openTime: '05:30',
        closeTime: '23:00',
        imageUrl:
            'https://www.freepik.com/free-photo/empty-parking-lot-parking-lane-outdoor-public-park_1243151.htm#fromView=keyword&page=1&position=11&uuid=ef38bc55-e22d-45aa-8d56-fc590e950b45&query=Ample+parking+spaces',
        features: ['Covered', 'Security', 'Easy Access'],
        estimatedTravelTime: 12,
        trafficCondition: 'medium',
        bestRoute: 'Via Main Road - Busy but direct',
      ),
      ParkingSpot(
        id: 'spot_3',
        name: 'Samaranayeke Parking',
        isOccupied: true,
        location: '62/3, Owilana Road, Beliatta',
        latitude: 6.0270,
        longitude: 80.7320,
        ownerId: 'owner_003', // NEW: Owner ID
        slotId: 'slot_C3',    // NEW: Slot ID
        pricePerHour: 100.0,
        rating: 4.0,
        totalReviews: 56,
        openTime: '24/7',
        closeTime: '24/7',
        imageUrl:
            'https://www.freepik.com/free-photo/electric-vehicle-parking_1243144.htm#fromView=keyword&page=1&position=35&uuid=ef38bc55-e22d-45aa-8d56-fc590e950b45&query=Ample+parking+spaces',
        features: ['24/7', 'Sea View', 'Security'],
        estimatedTravelTime: 5,
        trafficCondition: 'low',
        bestRoute: 'Via Coastal Road - Scenic route',
      ),
      ParkingSpot(
        id: 'spot_4',
        name: 'Wijeweera Parking',
        isOccupied: false,
        location: '62/4, Owilana Road, Beliatta',
        latitude: 6.0250,
        longitude: 80.7295,
        ownerId: 'owner_004', // NEW: Owner ID
        slotId: 'slot_D4',    // NEW: Slot ID
        pricePerHour: 80.0,
        rating: 3.8,
        totalReviews: 42,
        openTime: '07:00',
        closeTime: '20:00',
        imageUrl:
            'https://www.freepik.com/free-photo/empty-parking-lot-parking-lane-outdoor-public-park_1243151.htm#fromView=keyword&page=1&position=11&uuid=ef38bc55-e22d-45aa-8d56-fc590e950b45&query=Ample+parking+spaces',
        features: ['Cheap', 'Central Location'],
        estimatedTravelTime: 15,
        trafficCondition: 'high',
        bestRoute: 'Via Market Street - Heavy traffic',
      ),
      ParkingSpot(
        id: 'spot_5',
        name: 'Amarasinghe Parking',
        isOccupied: false,
        location: '62/5, Owilana Road, Beliatta',
        latitude: 6.0268,
        longitude: 80.7318,
        ownerId: 'owner_005', // NEW: Owner ID
        slotId: 'slot_E5',    // NEW: Slot ID
        pricePerHour: 200.0,
        rating: 4.7,
        totalReviews: 203,
        openTime: '05:00',
        closeTime: '24:00',
        imageUrl:
            'https://www.freepik.com/free-photo/empty-parking-lot_1243141.htm#fromView=keyword&page=1&position=14&uuid=ef38bc55-e22d-45aa-8d56-fc590e950b45&query=Ample+parking+spaces',
        features: ['Premium', 'Best View', 'Security', 'Valet'],
        estimatedTravelTime: 10,
        trafficCondition: 'medium',
        bestRoute: 'Via Lighthouse Road - Tourist route',
      ),
    ];
  }

  // Get nearby parking spots with traffic data
  Future<List<ParkingSpot>> getNearbyParkingSpots(
      double lat, double lng, double radiusInMeters) async {
    try {
      // Always use enhanced dummy spots with traffic data
      final enhancedSpots = _createEnhancedParkingSpots(lat, lng);

      // Filter spots within radius and add traffic data
      final nearbySpots = enhancedSpots.where((spot) {
        final distance =
            _calculateDistance(lat, lng, spot.latitude, spot.longitude);
        return distance <= radiusInMeters;
      }).toList();

      print(
          'Found ${nearbySpots.length} nearby parking spots within ${radiusInMeters}m');
      return nearbySpots;
    } catch (e) {
      print('Error getting nearby parking spots: $e');
      return [];
    }
  }

  // NEW: Stream version for real-time updates from Firebase space_owners collection
  Stream<List<ParkingSpot>> getParkingSpotsStream(
      double lat, double lng, double radiusInMeters) {
    try {
      return _firestore
          .collection('space_owners')
          .where('status', isEqualTo: 'kyc_submitted')
          .snapshots()
          .map((snapshot) {
        final spots = <ParkingSpot>[];

        for (var doc in snapshot.docs) {
          try {
            final data = doc.data();
            final kycStep3Data = data['kycStep3Data'] as Map<String, dynamic>?;

            if (kycStep3Data != null) {
              final locationLat = kycStep3Data['locationLatitude'];
              final locationLng = kycStep3Data['locationLongitude'];

              if (locationLat != null && locationLng != null) {
                final spotLat = (locationLat is num)
                    ? locationLat.toDouble()
                    : double.tryParse(locationLat.toString()) ?? 0.0;
                final spotLng = (locationLng is num)
                    ? locationLng.toDouble()
                    : double.tryParse(locationLng.toString()) ?? 0.0;

                // Calculate distance
                final distance =
                    _calculateDistance(lat, lng, spotLat, spotLng);

                // Only include spots within radius
                if (distance <= radiusInMeters && spotLat != 0.0 && spotLng != 0.0) {
                  final fullName = data['fullName'] ?? 'Parking Area';
                  final address = data['address'] ?? kycStep3Data['address'] ?? 'Location';
                  final ownerId = doc.id;

                  // Calculate travel time and traffic
                  final travelTime = _calculateTravelTime(distance);
                  final trafficCondition = _getTrafficCondition(travelTime);

                  spots.add(ParkingSpot(
                    id: '${ownerId}_general',
                    ownerId: ownerId,
                    slotId: 'general_slot',
                    name: fullName,
                    location: address,
                    latitude: spotLat,
                    longitude: spotLng,
                    isOccupied: false,
                    pricePerHour: 100.0,
                    rating: 4.5,
                    totalReviews: 0,
                    features: ['24/7 Access', 'CCTV', 'Security'],
                    imageUrl: data['profileImageUrl'] ?? '',
                    openTime: '00:00',
                    closeTime: '23:59',
                    estimatedTravelTime: travelTime,
                    bestRoute: _getBestRoute(distance),
                    trafficCondition: trafficCondition,
                  ));
                }
              }
            }
          } catch (e) {
            print('Error parsing space_owner ${doc.id}: $e');
          }
        }

        print('Found ${spots.length} parking spots from space_owners collection');
        return spots;
      });
    } catch (e) {
      print('Error getting parking spots stream: $e');
      // Return empty stream on error
      return Stream.value([]);
    }
  }

  // Helper method to calculate travel time in minutes
  int _calculateTravelTime(double distanceInMeters) {
    final distanceInKm = distanceInMeters / 1000;
    // Assume average speed of 30 km/h in city
    final timeInHours = distanceInKm / 30;
    return (timeInHours * 60).ceil();
  }

  // Helper method to determine traffic condition
  String _getTrafficCondition(int travelTime) {
    if (travelTime < 10) {
      return 'low';
    } else if (travelTime < 20) {
      return 'medium';
    } else {
      return 'high';
    }
  }

  // Helper method to get best route description
  String _getBestRoute(double distanceInMeters) {
    final distanceInKm = distanceInMeters / 1000;
    if (distanceInKm < 1) {
      return 'Direct route - ${(distanceInMeters).toStringAsFixed(0)}m';
    } else {
      return 'Via main road - ${distanceInKm.toStringAsFixed(1)}km';
    }
  }

  // Get all parking spots once (for map screen)
  Future<List<ParkingSpot>> getAllParkingSpotsOnce() async {
    try {
      final snapshot = await _firestore.collection('parking_spots').get();

      // If no spots in Firebase, return dummy spots
      if (snapshot.docs.isEmpty) {
        return _createEnhancedParkingSpots(6.026065, 80.731097);
      }

      return snapshot.docs
          .map((doc) => ParkingSpot.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('Error getting parking spots: $e');
      // Return dummy spots as fallback
      return _createEnhancedParkingSpots(6.026065, 80.731097);
    }
  }

  // Get available parking spots only
  Future<List<ParkingSpot>> getAvailableParkingSpots() async {
    try {
      final allSpots = await getAllParkingSpotsOnce();
      return allSpots.where((spot) => !spot.isOccupied).toList();
    } catch (e) {
      print('Error getting available parking spots: $e');
      return [];
    }
  }

  // Track driver's location updates
  Future<void> updateDriverLocation(
      String bookingId, double lat, double lng) async {
    try {
      await _firestore.collection('driver_bookings').doc(bookingId).update({
        'currentLocation': {'lat': lat, 'lng': lng},
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating driver location: $e');
    }
  }

  // Get active booking for user
  Stream<DocumentSnapshot?> getActiveBooking(String userId) {
    return _firestore
        .collection('driver_bookings')
        .where('driverId', isEqualTo: userId)
        .where('status', whereIn: ['reserved', 'active'])
        .limit(1)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.isNotEmpty ? snapshot.docs.first : null);
  }

  // Initialize default spots in Firebase with owner and slot info
  Future<void> initializeDefaultSpots() async {
    try {
      final query = await _firestore.collection('parking_spots').limit(1).get();
      if (query.docs.isEmpty) {
        print('Default parking spots initializing...');

        final spots = [
          {
            'name': 'A1',
            'location': 'Ground Floor - Zone A',
            'isOccupied': false,
            'latitude': 6.026065,
            'longitude': 80.731097,
            'ownerId': 'default_owner_001', // NEW
            'slotId': 'slot_A1',           // NEW
            'pricePerHour': 100.0,
            'rating': 4.0,
            'totalReviews': 25,
            'openTime': '06:00',
            'closeTime': '22:00',
            'features': ['Security', 'Easy Access']
          },
        ];

        for (final spot in spots) {
          await _firestore.collection('parking_spots').add({
            ...spot,
            'occupiedBy': null,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        print('Default parking spots created successfully');
      }
    } catch (e) {
      print('Error initializing parking spots: $e');
    }
  }
}