// services/review_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/review.dart';

class ReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Submit a review for a parking spot
  Future<void> submitReview({
    required String parkingSpotId,
    required double rating,
    required String comment,
    String? vehicleType,
    String? vehicleNumber,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      print('🔄 Submitting review for spot: $parkingSpotId');

      // Get user data for the review
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userName = userDoc.data()?['username'] ?? 'User';
      
      // NEW: Check if user has profile picture
      String? userProfilePicUrl;
      final hasProfilePic = userDoc.data()?['hasLocalProfilePicture'] ?? false;
      if (hasProfilePic) {
        // We'll store a flag instead of the actual image URL since it's local
        userProfilePicUrl = 'local://${user.uid}';
      }

      // Create review data
      final reviewData = {
        'parkingSpotId': parkingSpotId,
        'userId': user.uid,
        'userName': userName,
        'rating': rating,
        'comment': comment,
        'vehicleType': vehicleType,
        'vehicleNumber': vehicleNumber,
        'userProfilePicUrl': userProfilePicUrl, // NEW
        'createdAt': FieldValue.serverTimestamp(),
      };

      print('📝 Review data: $reviewData');

      // Submit review to Firestore
      final reviewRef = await _firestore.collection('parking_reviews').add(reviewData);
      
      print('✅ Review submitted successfully! ID: ${reviewRef.id}');

      // Update parking spot average rating
      await _updateParkingSpotRating(parkingSpotId);
      
    } catch (e) {
      print('❌ ERROR submitting review: $e');
      throw Exception('Failed to submit review: $e');
    }
  }

  // Get reviews for a specific parking spot - WITHOUT INDEX
  Stream<List<ParkingReview>> getReviewsForSpot(String parkingSpotId) {
    return _firestore
        .collection('parking_reviews')
        .snapshots()
        .map((snapshot) {
          print('📊 Total reviews in collection: ${snapshot.docs.length}');
          
          // Manual filtering and sorting
          final allReviews = snapshot.docs
              .map((doc) {
                try {
                  return ParkingReview.fromFirestore(doc.data(), doc.id);
                } catch (e) {
                  print('❌ Error parsing review ${doc.id}: $e');
                  return null;
                }
              })
              .where((review) => review != null)
              .cast<ParkingReview>()
              .toList();
          
          // Filter by parkingSpotId
          final filteredReviews = allReviews
              .where((review) => review.parkingSpotId == parkingSpotId)
              .toList();
          
          print('🎯 Reviews for spot $parkingSpotId: ${filteredReviews.length}');
          
          // Sort by date (newest first)
          filteredReviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          
          return filteredReviews;
        });
  }

  // Get user's review for a specific parking spot
  Stream<ParkingReview?> getUserReviewForSpot(String parkingSpotId) {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    return _firestore
        .collection('parking_reviews')
        .snapshots()
        .map((snapshot) {
          final userReviews = snapshot.docs
              .map((doc) => ParkingReview.fromFirestore(doc.data(), doc.id))
              .where((review) => 
                  review.parkingSpotId == parkingSpotId && 
                  review.userId == user.uid)
              .toList();
          
          return userReviews.isNotEmpty ? userReviews.first : null;
        });
  }

  // Update parking spot average rating
  Future<void> _updateParkingSpotRating(String parkingSpotId) async {
    try {
      final reviewsSnapshot = await _firestore
          .collection('parking_reviews')
          .get();

      // Manual filtering
      final spotReviews = reviewsSnapshot.docs
          .map((doc) => ParkingReview.fromFirestore(doc.data(), doc.id))
          .where((review) => review.parkingSpotId == parkingSpotId)
          .toList();

      if (spotReviews.isNotEmpty) {
        double totalRating = 0;
        for (final review in spotReviews) {
          totalRating += review.rating;
        }

        final averageRating = totalRating / spotReviews.length;
        final totalReviews = spotReviews.length;

        print('📈 Updating spot rating: $averageRating ($totalReviews reviews)');

        await _firestore.collection('parking_spots').doc(parkingSpotId).update({
          'rating': double.parse(averageRating.toStringAsFixed(1)),
          'totalReviews': totalReviews,
        });
        
        print('✅ Spot rating updated successfully!');
      }
    } catch (e) {
      print('❌ Error updating parking spot rating: $e');
    }
  }

  // Check if user has already reviewed a spot
  Future<bool> hasUserReviewedSpot(String parkingSpotId) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final snapshot = await _firestore
        .collection('parking_reviews')
        .get();

    final userReviews = snapshot.docs
        .map((doc) => ParkingReview.fromFirestore(doc.data(), doc.id))
        .where((review) => 
            review.parkingSpotId == parkingSpotId && 
            review.userId == user.uid)
        .toList();

    return userReviews.isNotEmpty;
  }
}