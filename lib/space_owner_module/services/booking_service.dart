import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // Send booking notification to API (simulate API call)
  Future<Map<String, dynamic>> sendBookingNotification({
    required String customerName,
    required String vehicleType,
    required String slotNumber,
    required DateTime bookingTime,
    required int duration,
    required double amount,
  }) async {
    try {
      // Simulate API call delay
      await Future.delayed(const Duration(seconds: 1));

      // In real implementation, this would be an HTTP POST to your API
      // For now, we'll store in Firestore as a notification

      final ownerId = _auth.currentUser?.uid;
      if (ownerId == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      final notificationData = {
        'type': 'new_booking',
        'customerName': customerName,
        'vehicleType': vehicleType,
        'slotNumber': slotNumber,
        'bookingTime': bookingTime,
        'duration': duration,
        'amount': amount,
        'status': 'pending', // pending, accepted, cancelled
        'createdAt': FieldValue.serverTimestamp(),
        'ownerId': ownerId,
      };

      final docRef = await _firestore
          .collection('booking_notifications')
          .add(notificationData);

      return {
        'success': true,
        'message': 'Booking notification sent',
        'notificationId': docRef.id
      };
    } catch (e) {
      return {'success': false, 'message': 'Failed to send notification: $e'};
    }
  }

  // Accept booking from driver_bookings collection
  Future<Map<String, dynamic>> acceptBooking(String bookingId) async {
    try {
      final ownerId = _auth.currentUser?.uid;
      if (ownerId == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      // Get booking data
      final doc =
          await _firestore.collection('driver_bookings').doc(bookingId).get();

      if (!doc.exists || doc.data() == null) {
        return {'success': false, 'message': 'Booking not found'};
      }

      final data = doc.data()!;
      final slotId = data['slotId'] as String?;

      // Verify this booking belongs to current space owner
      if (slotId != null) {
        final parts = slotId.split('_');
        final spaceowner = parts.isNotEmpty ? parts.first : '';
        if (spaceowner != ownerId) {
          return {
            'success': false,
            'message': 'Unauthorized: Not your booking'
          };
        }
      }

      // Get holdAmount from booking data
      final holdAmount = (data['holdAmount'] as num?)?.toDouble() ?? 0.0;

      // Update booking status to accepted
      await _firestore.collection('driver_bookings').doc(bookingId).update({
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
        'acceptedBy': ownerId,
      });

      // Add holdAmount to space owner's sales
      if (holdAmount > 0) {
        final ownerDoc =
            await _firestore.collection('space_owners').doc(ownerId).get();
        if (ownerDoc.exists) {
          final currentSales =
              (ownerDoc.data()?['totalSales'] as num?)?.toDouble() ?? 0.0;
          await _firestore.collection('space_owners').doc(ownerId).update({
            'totalSales': currentSales + holdAmount,
            'lastSaleAmount': holdAmount,
            'lastSaleAt': FieldValue.serverTimestamp(),
          });

          // Mark that holdAmount was added to sales (to be removed on first scan)
          await _firestore.collection('driver_bookings').doc(bookingId).update({
            'holdAmountAddedToSales': true,
            'holdAmountInSales': holdAmount,
          });

          // Create sales notification - Added Amount with loading indicator
          await _firestore.collection('space_owner_notifications').add({
            'spaceOwnerId': ownerId,
            'title': 'Hold Amount Added 💰',
            'message':
                'Hold amount LKR ${holdAmount.toStringAsFixed(2)} added to your revenue',
            'amount': holdAmount,
            'bookingId': bookingId,
            'type': 'sale_added',
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });

          print(
              '💰 [BOOKING SERVICE] Added LKR $holdAmount to sales for owner $ownerId');
          print(
              '📝 [BOOKING SERVICE] Marked holdAmount to be removed on first scan');
        }
      }

      print(
          '✅ [BOOKING SERVICE] Booking $bookingId accepted by owner $ownerId');
      return {'success': true, 'message': 'Booking accepted'};
    } catch (e) {
      print('❌ [BOOKING SERVICE] Failed to accept booking: $e');
      return {'success': false, 'message': 'Failed to accept booking: $e'};
    }
  }

  // Reject/Cancel booking from driver_bookings collection
  Future<Map<String, dynamic>> cancelBooking(String bookingId) async {
    try {
      final ownerId = _auth.currentUser?.uid;
      if (ownerId == null) {
        return {'success': false, 'message': 'Not authenticated'};
      }

      // Get booking data
      final doc =
          await _firestore.collection('driver_bookings').doc(bookingId).get();

      if (!doc.exists || doc.data() == null) {
        return {'success': false, 'message': 'Booking not found'};
      }

      final data = doc.data()!;
      final slotId = data['slotId'] as String?;

      // Verify this booking belongs to current space owner
      if (slotId != null) {
        final parts = slotId.split('_');
        final spaceowner = parts.isNotEmpty ? parts.first : '';
        if (spaceowner != ownerId) {
          return {
            'success': false,
            'message': 'Unauthorized: Not your booking'
          };
        }
      }

      // Update booking status to rejected
      await _firestore.collection('driver_bookings').doc(bookingId).update({
        'status': 'rejected',
        'rejectedAt': FieldValue.serverTimestamp(),
        'rejectedBy': ownerId,
      });

      print(
          '✅ [BOOKING SERVICE] Booking $bookingId rejected by owner $ownerId');
      return {'success': true, 'message': 'Booking rejected'};
    } catch (e) {
      print('❌ [BOOKING SERVICE] Failed to reject booking: $e');
      return {'success': false, 'message': 'Failed to reject booking: $e'};
    }
  }

  // Get pending booking notifications from driver_bookings
  Stream<QuerySnapshot> getPendingBookingNotifications() {
    final ownerId = _auth.currentUser?.uid;
    if (ownerId == null) return const Stream.empty();

    print(
        '🔍 [BOOKING SERVICE] Getting pending notifications for owner: $ownerId');

    // Query pending bookings for the current owner using EITHER ownerId OR spaceOwnerId
    // Since Firestore doesn't support OR queries directly, we'll get all pending and filter client-side
    // OR we can use spaceOwnerId if that field exists in driver_bookings
    return _firestore
        .collection('driver_bookings')
        .where('status', isEqualTo: 'pending')
        .snapshots();
    // Note: We're fetching all pending bookings and will filter by slotId prefix on the client side
    // This is necessary because driver_bookings may not have ownerId or spaceOwnerId field
  }

  // Get all bookings for the owner from driver_bookings
  Stream<QuerySnapshot> getOwnerBookings() {
    final ownerId = _auth.currentUser?.uid;
    if (ownerId == null) return const Stream.empty();

    // Query driver_bookings collection for ALL bookings (accepted, cancelled, rejected)
    // Note: This returns ALL bookings, filtering by spaceowner and status
    // should be done client-side since slotId matching requires startsWith
    // PERFORMANCE: Limit to latest 50 bookings
    return _firestore
        .collection('driver_bookings')
        .where('status',
            whereIn: ['accepted', 'cancelled', 'rejected', 'active'])
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots();
  }
}
