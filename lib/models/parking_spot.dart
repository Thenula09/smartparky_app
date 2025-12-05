import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

import 'package:flutter/material.dart';

class ParkingSpot {
  final String id;
  final String name;
  final bool isOccupied;
  final String location;
  final String? occupiedBy;
  final DateTime? createdAt;
  final double latitude;
  final double longitude;
  
  // New fields for detailed information
  final double pricePerHour;
  final double rating;
  final int totalReviews;
  final String openTime;
  final String closeTime;
  final String imageUrl;
  final List<String> features;

  // NEW: Owner and Slot information
  final String ownerId;    // Space owner ID
  final String slotId;     // Specific slot ID

  // Traffic and navigation info
  final int estimatedTravelTime; // in minutes
  final String trafficCondition; // 'low', 'medium', 'high'
  final String bestRoute; // Route description

  ParkingSpot({
    required this.id,
    required this.name,
    required this.isOccupied,
    required this.location,
    this.occupiedBy,
    this.createdAt,
    required this.latitude,
    required this.longitude,
    required this.ownerId,    // NEW: required
    required this.slotId,     // NEW: required
    this.pricePerHour = 0.0,
    this.rating = 0.0,
    this.totalReviews = 0,
    this.openTime = '08:00',
    this.closeTime = '20:00',
    this.imageUrl = '',
    this.features = const [],
    this.estimatedTravelTime = 0,
    this.trafficCondition = 'low',
    this.bestRoute = '',
  });

  factory ParkingSpot.fromFirestore(Map<String, dynamic> data, String id) {
    return ParkingSpot(
      id: id,
      name: data['name'] ?? '',
      isOccupied: data['isOccupied'] ?? false,
      location: data['location'] ?? 'Unknown',
      occupiedBy: data['occupiedBy'],
      latitude: data['latitude']?.toDouble() ?? _getDefaultLatitude(),
      longitude: data['longitude']?.toDouble() ?? _getDefaultLongitude(),
      ownerId: data['ownerId'] ?? 'default_owner',      // NEW
      slotId: data['slotId'] ?? 'default_slot',         // NEW
      pricePerHour: data['pricePerHour']?.toDouble() ?? 100.0,
      rating: data['rating']?.toDouble() ?? 4.0,
      totalReviews: data['totalReviews']?.toInt() ?? 0,
      openTime: data['openTime'] ?? '08:00',
      closeTime: data['closeTime'] ?? '20:00',
      imageUrl: data['imageUrl'] ?? '',
      features: List<String>.from(data['features'] ?? []),
      estimatedTravelTime: data['estimatedTravelTime']?.toInt() ?? 0,
      trafficCondition: data['trafficCondition'] ?? 'low',
      bestRoute: data['bestRoute'] ?? '',
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : null,
    );
  }

  static double _getDefaultLatitude() => 6.026065;
  static double _getDefaultLongitude() => 80.731097;

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'isOccupied': isOccupied,
      'location': location,
      'occupiedBy': occupiedBy,
      'latitude': latitude, 
      'longitude': longitude,  
      'ownerId': ownerId,      // NEW
      'slotId': slotId,        // NEW
      'pricePerHour': pricePerHour,
      'rating': rating,
      'totalReviews': totalReviews,
      'openTime': openTime,
      'closeTime': closeTime,
      'imageUrl': imageUrl,
      'features': features,
      'estimatedTravelTime': estimatedTravelTime,
      'trafficCondition': trafficCondition,
      'bestRoute': bestRoute,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }

  // Traffic condition color
  Color get trafficColor {
    switch (trafficCondition) {
      case 'low': return Colors.green;
      case 'medium': return Colors.orange;
      case 'high': return Colors.red;
      default: return Colors.green;
    }
  }

  String get trafficText {
    switch (trafficCondition) {
      case 'low': return 'Light Traffic';
      case 'medium': return 'Moderate Traffic';
      case 'high': return 'Heavy Traffic';
      default: return 'Light Traffic';
    }
  }

  // Helper method to check if spot has basic info
  bool get hasBasicInfo => latitude != 0.0 && longitude != 0.0;

  // Helper method to get distance from current location (in meters)
  double calculateDistance(double currentLat, double currentLng) {
    const double earthRadius = 6371000; // meters
    
    double dLat = _toRadians(latitude - currentLat);
    double dLng = _toRadians(longitude - currentLng);
    
    double a = sin(dLat/2) * sin(dLat/2) +
        cos(_toRadians(currentLat)) * cos(_toRadians(latitude)) *
        sin(dLng/2) * sin(dLng/2);
    
    double c = 2 * atan2(sqrt(a), sqrt(1-a));
    
    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * pi / 180;
  }

  // Copy with method for updates
  ParkingSpot copyWith({
    String? id,
    String? name,
    bool? isOccupied,
    String? location,
    String? occupiedBy,
    DateTime? createdAt,
    double? latitude,
    double? longitude,
    String? ownerId,    // NEW
    String? slotId,     // NEW
    double? pricePerHour,
    double? rating,
    int? totalReviews,
    String? openTime,
    String? closeTime,
    String? imageUrl,
    List<String>? features,
    int? estimatedTravelTime,
    String? trafficCondition,
    String? bestRoute,
  }) {
    return ParkingSpot(
      id: id ?? this.id,
      name: name ?? this.name,
      isOccupied: isOccupied ?? this.isOccupied,
      location: location ?? this.location,
      occupiedBy: occupiedBy ?? this.occupiedBy,
      createdAt: createdAt ?? this.createdAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      ownerId: ownerId ?? this.ownerId,      // NEW
      slotId: slotId ?? this.slotId,         // NEW
      pricePerHour: pricePerHour ?? this.pricePerHour,
      rating: rating ?? this.rating,
      totalReviews: totalReviews ?? this.totalReviews,
      openTime: openTime ?? this.openTime,
      closeTime: closeTime ?? this.closeTime,
      imageUrl: imageUrl ?? this.imageUrl,
      features: features ?? this.features,
      estimatedTravelTime: estimatedTravelTime ?? this.estimatedTravelTime,
      trafficCondition: trafficCondition ?? this.trafficCondition,
      bestRoute: bestRoute ?? this.bestRoute,
    );
  }

  @override
  String toString() {
    return 'ParkingSpot{id: $id, name: $name, isOccupied: $isOccupied, location: $location, ownerId: $ownerId, slotId: $slotId}';
  }
}