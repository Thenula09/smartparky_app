import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/driver_parking.dart';

class DriverParkingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Create new parking request
  Future<void> createParkingRequest({
    required String vehicleNumber,
    required String vehicleType,
    required String location,
    double? latitude,
    double? longitude,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      await _firestore.collection('driver_parking').add({
        'driverId': user.uid,
        'vehicleNumber': vehicleNumber,
        'vehicleType': vehicleType,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error creating parking request: $e');
      throw Exception('Failed to create parking request: $e');
    }
  }

  // Get driver's parking history - WITHOUT ORDER BY (temporary)
  Stream<List<DriverParking>> getDriverParkingHistory() {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    return _firestore
        .collection('driver_parking')
        .where('driverId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      // Manual sorting in code
      final docs = snapshot.docs;
      docs.sort((a, b) {
        final aData = a.data();
        final bData = b.data();
        final aTime = aData['createdAt'] ?? Timestamp.now();
        final bTime = bData['createdAt'] ?? Timestamp.now();
        return (bTime as Timestamp).compareTo(aTime as Timestamp);
      });
      
      return docs
          .map((doc) => DriverParking.fromFirestore(doc.data(), doc.id))
          .toList();
    });
  }

  // Update parking status
  Future<void> updateParkingStatus(String parkingId, String status) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      await _firestore.collection('driver_parking').doc(parkingId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating parking status: $e');
      throw Exception('Failed to update parking status: $e');
    }
  }

  // Get active parking - WITHOUT COMPLEX QUERY (temporary)
  Stream<DriverParking?> getActiveParking() {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    return _firestore
        .collection('driver_parking')
        .where('driverId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      // Manual filtering in code
      final activeDocs = snapshot.docs.where((doc) {
        final data = doc.data();
        final status = data['status'] ?? 'pending';
        return status == 'pending' || status == 'parked';
      }).toList();

      if (activeDocs.isEmpty) return null;
      
      // Manual sorting by date
      activeDocs.sort((a, b) {
        final aData = a.data();
        final bData = b.data();
        final aTime = aData['createdAt'] ?? Timestamp.now();
        final bTime = bData['createdAt'] ?? Timestamp.now();
        return (bTime as Timestamp).compareTo(aTime as Timestamp);
      });

      return DriverParking.fromFirestore(activeDocs.first.data(), activeDocs.first.id);
    });
  }
}