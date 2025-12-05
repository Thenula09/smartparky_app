import 'package:cloud_firestore/cloud_firestore.dart';

class PendingOwnerService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Save pending owner to Firestore after KYC submission
  Future<Map<String, dynamic>> savePendingOwner({
    required String uid,
    required String email,
    required String fullName,
    required String phoneNumber,
    required String address,
    required Map<String, dynamic> kycData,
  }) async {
    try {
      final pendingOwnerData = {
        'uid': uid,
        'email': email,
        'fullName': fullName,
        'phoneNumber': phoneNumber,
        'address': address,
        'kycData': kycData,
        'status': 'kyc_submitted',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('pending_owners')
          .doc(uid)
          .set(pendingOwnerData);

      print('✅ Pending owner saved to Firestore');

      // Create notification for admin
      await _createAdminNotification(uid, fullName);

      return {'success': true, 'message': 'KYC submitted successfully'};
    } catch (e) {
      print('❌ Error saving pending owner: $e');
      return {'success': false, 'message': 'Failed to submit KYC: $e'};
    }
  }

  // Create notification for admin about new KYC submission
  Future<void> _createAdminNotification(
      String ownerUid, String ownerName) async {
    try {
      await _firestore.collection('admin_notifications').add({
        'type': 'new_kyc_submission',
        'ownerUid': ownerUid,
        'ownerName': ownerName,
        'title': 'New KYC Submission',
        'message': '$ownerName has submitted KYC documents for verification',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Admin notification created');
    } catch (e) {
      print('❌ Error creating admin notification: $e');
    }
  }

  // Get pending owner data
  Future<Map<String, dynamic>?> getPendingOwner(String uid) async {
    try {
      final doc = await _firestore.collection('pending_owners').doc(uid).get();

      if (!doc.exists) {
        return null;
      }

      return doc.data();
    } catch (e) {
      print('❌ Error getting pending owner: $e');
      return null;
    }
  }

  // Check if owner has pending KYC
  Future<bool> hasPendingKyc(String uid) async {
    try {
      final doc = await _firestore.collection('pending_owners').doc(uid).get();

      return doc.exists && doc.data()?['status'] == 'kyc_submitted';
    } catch (e) {
      return false;
    }
  }

  // Admin: Approve KYC and move to verified owners
  Future<Map<String, dynamic>> approveKyc({
    required String ownerUid,
    required String adminUid,
    required String password, // For creating Firebase Auth account
  }) async {
    try {
      // Get pending owner data
      final pendingDoc =
          await _firestore.collection('pending_owners').doc(ownerUid).get();

      if (!pendingDoc.exists) {
        return {'success': false, 'message': 'Pending owner not found'};
      }

      final pendingData = pendingDoc.data()!;

      // Create verified owner document
      final verifiedOwnerData = {
        'uid': ownerUid,
        'email': pendingData['email'],
        'fullName': pendingData['fullName'],
        'phoneNumber': pendingData['phoneNumber'],
        'address': pendingData['address'],
        'kycData': pendingData['kycData'],
        'kycStatus': 'approved',
        'verifiedAt': FieldValue.serverTimestamp(),
        'verifiedBy': adminUid,
        'createdAt': pendingData['createdAt'],
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Save to space_owners collection
      await _firestore
          .collection('space_owners')
          .doc(ownerUid)
          .set(verifiedOwnerData);

      // NOTE: Keep pending_owners as backup - DO NOT DELETE
      // This preserves original KYC data for audit and recovery purposes
      // await _firestore.collection('pending_owners').doc(ownerUid).delete();

      // Create notification for owner (1-minute auto-delete)
      await _createOwnerNotification(
        ownerUid,
        pendingData['fullName'],
      );

      print('✅ KYC approved and owner verified');

      return {'success': true, 'message': 'KYC approved successfully'};
    } catch (e) {
      print('❌ Error approving KYC: $e');
      return {'success': false, 'message': 'Failed to approve KYC: $e'};
    }
  }

  // Create notification for owner about KYC approval
  Future<void> _createOwnerNotification(
      String ownerUid, String ownerName) async {
    try {
      final deletesAt = DateTime.now().add(const Duration(minutes: 1));

      await _firestore.collection('kyc_notifications').add({
        'ownerUid': ownerUid,
        'type': 'kyc_approved',
        'title': 'KYC Approved! 🎉',
        'message':
            'Congratulations $ownerName! Your account has been verified.',
        'read': false,
        'autoDelete': true,
        'deletesAt': Timestamp.fromDate(deletesAt),
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Owner notification created with 1-minute auto-delete');
    } catch (e) {
      print('❌ Error creating owner notification: $e');
    }
  }

  // Get notifications for owner
  Stream<QuerySnapshot> getOwnerNotifications(String ownerUid) {
    return _firestore
        .collection('kyc_notifications')
        .where('ownerUid', isEqualTo: ownerUid)
        .where('read', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Mark notification as read
  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _firestore
          .collection('kyc_notifications')
          .doc(notificationId)
          .update({'read': true});
    } catch (e) {
      print('❌ Error marking notification as read: $e');
    }
  }

  // Auto-delete expired notifications (should be called periodically)
  Future<void> deleteExpiredNotifications() async {
    try {
      final now = Timestamp.now();

      final expiredDocs = await _firestore
          .collection('kyc_notifications')
          .where('autoDelete', isEqualTo: true)
          .where('deletesAt', isLessThan: now)
          .get();

      for (var doc in expiredDocs.docs) {
        await doc.reference.delete();
      }

      if (expiredDocs.docs.isNotEmpty) {
        print('✅ Deleted ${expiredDocs.docs.length} expired notifications');
      }
    } catch (e) {
      print('❌ Error deleting expired notifications: $e');
    }
  }
}
