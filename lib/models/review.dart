// models/review.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class ParkingReview {
  final String id;
  final String parkingSpotId;
  final String userId;
  final String userName;
  final double rating;
  final String comment;
  final DateTime createdAt;
  final String? vehicleType;
  final String? vehicleNumber;
  final String? userProfilePicUrl; // NEW: Add profile picture URL

  ParkingReview({
    required this.id,
    required this.parkingSpotId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.vehicleType,
    this.vehicleNumber,
    this.userProfilePicUrl, // NEW
  });

  factory ParkingReview.fromFirestore(Map<String, dynamic> data, String id) {
    return ParkingReview(
      id: id,
      parkingSpotId: data['parkingSpotId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Anonymous',
      rating: data['rating']?.toDouble() ?? 0.0,
      comment: data['comment'] ?? '',
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      vehicleType: data['vehicleType'],
      vehicleNumber: data['vehicleNumber'],
      userProfilePicUrl: data['userProfilePicUrl'], // NEW
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'parkingSpotId': parkingSpotId,
      'userId': userId,
      'userName': userName,
      'rating': rating,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
      'vehicleType': vehicleType,
      'vehicleNumber': vehicleNumber,
      'userProfilePicUrl': userProfilePicUrl, // NEW
    };
  }
}