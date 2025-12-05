import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/space_owner.dart';

class SpaceOwnerAuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  SpaceOwner? _currentOwner;
  User? get currentUser => _auth.currentUser;
  SpaceOwner? get currentOwner => _currentOwner;
  bool get isAuthenticated =>
      _currentOwner != null && _auth.currentUser != null;

  SpaceOwnerAuthService() {
    // Load owner data when service is created
    if (_auth.currentUser != null) {
      print(
          '🚀 SpaceOwnerAuthService initialized with user: ${_auth.currentUser!.uid}');
      loadOwnerData();
      _setupRealtimeListener();
    }

    // Listen for auth state changes
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        print('🔄 Auth state changed - User logged in: ${user.uid}');
        loadOwnerData();
        _setupRealtimeListener();
      } else {
        print('🔄 Auth state changed - User logged out');
        _currentOwner = null;
        notifyListeners();
      }
    });
  }

  // Setup real-time listener for owner data changes
  void _setupRealtimeListener() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    print('📡 Setting up real-time listener for owner: $uid');

    // Listen to space_owners first (approved users)
    _firestore
        .collection('space_owners')
        .doc(uid)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.data()!;
        _currentOwner = SpaceOwner.fromJson(data);
        notifyListeners();
        print(
            '🔄 Real-time update from space_owners: ${_currentOwner?.fullName}');
      } else {
        // If not in space_owners, listen to pending_owners
        _firestore
            .collection('pending_owners')
            .doc(uid)
            .snapshots()
            .listen((pendingSnapshot) {
          if (pendingSnapshot.exists) {
            final data = pendingSnapshot.data()!;
            _currentOwner = SpaceOwner.fromJson(data);
            notifyListeners();
            print(
                '🔄 Real-time update from pending_owners: ${_currentOwner?.fullName}');
          }
        });
      }
    });
  }

  // Register new space owner
  Future<Map<String, dynamic>> registerOwner({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      print('🔄 Starting registration for: $email');

      // Create user in Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('User creation failed');
      }

      print('✅ Firebase Auth user created: ${user.uid}');

      // Create space owner document in Firestore
      final spaceOwner = SpaceOwner(
        uid: user.uid,
        email: email,
        fullName: fullName,
        createdAt: DateTime.now(),
        kycStatus: KYCStatus.pending,
      );

      final ownerData = spaceOwner.toJson();

      // Save to BOTH collections for data consistency
      await _firestore.collection('space_owners').doc(user.uid).set(ownerData);
      await _firestore
          .collection('pending_owners')
          .doc(user.uid)
          .set(ownerData);

      print(
          '✅ Space owner document created in both space_owners and pending_owners');

      // Load the owner data
      await loadOwnerData();

      return {
        'success': true,
        'message': 'Registration successful',
        'user': user,
      };
    } on FirebaseAuthException catch (e) {
      String message = 'Registration failed';

      if (e.code == 'weak-password') {
        message = 'Password is too weak';
      } else if (e.code == 'email-already-in-use') {
        message = 'Email is already registered';
      } else if (e.code == 'invalid-email') {
        message = 'Invalid email address';
      }

      print('❌ Firebase Auth Error: ${e.code} - $message');
      return {'success': false, 'message': message};
    } catch (e) {
      print('❌ Registration error: $e');
      return {'success': false, 'message': 'Registration failed: $e'};
    }
  }

  // Sign in existing space owner
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      print('🔄 Attempting sign in for: $email');

      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('Sign in failed - no user returned');
      }

      print('✅ Firebase Auth sign in successful: ${user.uid}');

      // Load owner data from Firestore (checks both space_owners and pending_owners)
      final loadResult = await loadOwnerData();

      // Check if space_owners has complete data, if not check pending_owners
      final spaceOwnerDoc =
          await _firestore.collection('space_owners').doc(user.uid).get();
      final pendingDoc =
          await _firestore.collection('pending_owners').doc(user.uid).get();

      if (spaceOwnerDoc.exists && pendingDoc.exists) {
        // User exists in both - check if space_owners has complete data
        final spaceData = spaceOwnerDoc.data()!;
        final pendingData = pendingDoc.data()!;

        // Check if space_owners is missing slot/KYC data that pending_owners has
        final needsDataCopy = (spaceData['vehicleCategories'] == null &&
                pendingData['vehicleCategories'] != null) ||
            (spaceData['slotSummary'] == null &&
                pendingData['slotSummary'] != null) ||
            (spaceData['spaceDetails'] == null &&
                pendingData['spaceDetails'] != null);

        if (needsDataCopy) {
          print(
              '🔄 Copying complete data from pending_owners to space_owners...');

          // Copy all data from pending_owners to space_owners
          final updatedData = Map<String, dynamic>.from(spaceData);

          // Copy slot and space data
          if (pendingData['vehicleCategories'] != null) {
            updatedData['vehicleCategories'] = pendingData['vehicleCategories'];
            print('   ✅ Copied vehicleCategories');
          }
          if (pendingData['slotSummary'] != null) {
            updatedData['slotSummary'] = pendingData['slotSummary'];
            print('   ✅ Copied slotSummary');
          }
          if (pendingData['spaceDetails'] != null) {
            updatedData['spaceDetails'] = pendingData['spaceDetails'];
            print('   ✅ Copied spaceDetails');
          }
          if (pendingData['kycData'] != null) {
            updatedData['kycData'] = pendingData['kycData'];
            print('   ✅ Copied kycData');
          }
          if (pendingData['kycStep1Data'] != null) {
            updatedData['kycStep1Data'] = pendingData['kycStep1Data'];
          }
          if (pendingData['kycStep2Data'] != null) {
            updatedData['kycStep2Data'] = pendingData['kycStep2Data'];
          }
          if (pendingData['kycStep3Data'] != null) {
            updatedData['kycStep3Data'] = pendingData['kycStep3Data'];
          }
          if (pendingData['kycStep4Data'] != null) {
            updatedData['kycStep4Data'] = pendingData['kycStep4Data'];
          }
          if (pendingData['kycStep5Data'] != null) {
            updatedData['kycStep5Data'] = pendingData['kycStep5Data'];
          }
          if (pendingData['bankDetails'] != null) {
            updatedData['bankDetails'] = pendingData['bankDetails'];
          }
          if (pendingData['selectedDistrict'] != null) {
            updatedData['selectedDistrict'] = pendingData['selectedDistrict'];
          }
          if (pendingData['hourlyPricing'] != null) {
            updatedData['hourlyPricing'] = pendingData['hourlyPricing'];
          }

          // Update space_owners with complete data
          await _firestore
              .collection('space_owners')
              .doc(user.uid)
              .set(updatedData);
          print('✅ Data copied successfully to space_owners');

          // Reload owner data
          await loadOwnerData();
        }
      } else if (!loadResult['success']) {
        print(
            '⚠️ No existing owner data found - checking if user exists in pending_owners');

        if (pendingDoc.exists) {
          print('✅ User found in pending_owners - copying to space_owners');

          // Copy complete data from pending_owners to space_owners
          final pendingData = pendingDoc.data()!;
          await _firestore
              .collection('space_owners')
              .doc(user.uid)
              .set(pendingData);
          print('✅ Data copied from pending_owners to space_owners');

          await loadOwnerData(); // Reload with new data
        } else {
          print(
              '⚠️ User not found in either collection - creating basic profile');
          // If owner data doesn't exist, create basic profile
          final spaceOwner = SpaceOwner(
            uid: user.uid,
            email: email,
            fullName: 'Space Owner', // Default name
            createdAt: DateTime.now(),
            kycStatus: KYCStatus.pending,
          );

          await _firestore.collection('space_owners').doc(user.uid).set(
                spaceOwner.toJson(),
              );

          await loadOwnerData();
        }
      }

      print(
          '✅ Sign in complete - Owner data loaded: ${_currentOwner?.fullName}');
      print('   KYC Status: ${_currentOwner?.kycStatus}');
      print('   Email: ${_currentOwner?.email}');

      return {
        'success': true,
        'message': 'Login successful',
        'user': user,
        'owner': _currentOwner,
      };
    } on FirebaseAuthException catch (e) {
      String message = 'Login failed';

      if (e.code == 'user-not-found') {
        message = 'No user found with this email';
      } else if (e.code == 'wrong-password') {
        message = 'Incorrect password';
      } else if (e.code == 'invalid-email') {
        message = 'Invalid email address';
      } else if (e.code == 'user-disabled') {
        message = 'This account has been disabled';
      }

      print('❌ Firebase Auth Error: ${e.code} - $message');
      return {'success': false, 'message': message};
    } catch (e) {
      print('❌ Sign in error: $e');
      return {'success': false, 'message': 'Login failed: $e'};
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _currentOwner = null;
      notifyListeners();
      print('✅ Signed out successfully');
    } catch (e) {
      print('❌ Sign out error: $e');
      throw e;
    }
  }

  // Update profile
  Future<Map<String, dynamic>> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? profileImageUrl,
    String? address,
  }) async {
    if (!isAuthenticated) {
      return {'success': false, 'message': 'Not authenticated'};
    }

    final uid = _auth.currentUser!.uid;
    final updates = <String, dynamic>{};

    if (fullName != null) updates['fullName'] = fullName;
    if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
    if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;
    if (address != null) updates['address'] = address;

    updates['updatedAt'] = FieldValue.serverTimestamp();

    try {
      await _firestore.collection('space_owners').doc(uid).update(updates);
      await loadOwnerData();
      return {'success': true, 'message': 'Profile updated successfully'};
    } catch (e) {
      print('❌ Update profile error: $e');
      return {'success': false, 'message': 'Update failed: $e'};
    }
  }

  // Submit KYC
  Future<Map<String, dynamic>> submitKYC(Map<String, dynamic> kycData) async {
    if (!isAuthenticated) {
      return {'success': false, 'message': 'Not authenticated'};
    }

    final uid = _auth.currentUser!.uid;

    try {
      // Add submittedAt timestamp
      final completeKYCData = {
        ...kycData,
        'submittedAt': FieldValue.serverTimestamp(),
      };

      // Update the space owner document with KYC data
      await _firestore.collection('space_owners').doc(uid).update({
        'kycDetails': completeKYCData,
        'kycStatus': 'submitted',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Reload owner data
      await loadOwnerData();

      return {'success': true, 'message': 'KYC submitted successfully'};
    } catch (e) {
      print('❌ KYC submission error: $e');
      return {'success': false, 'message': 'KYC submission failed: $e'};
    }
  }

  // Load owner data from Firestore
  Future<Map<String, dynamic>> loadOwnerData() async {
    if (_auth.currentUser == null) {
      print('❌ loadOwnerData: No authenticated user');
      return {'success': false, 'message': 'Not authenticated'};
    }

    final uid = _auth.currentUser!.uid;
    print('🔍 loadOwnerData: Loading data for user: $uid');

    try {
      // First check space_owners (approved users)
      final approvedDoc =
          await _firestore.collection('space_owners').doc(uid).get();

      if (approvedDoc.exists) {
        final data = approvedDoc.data()!;
        _currentOwner = SpaceOwner.fromJson(data);
        notifyListeners();
        print('✅ Owner data loaded from space_owners (approved)');
        print('   Name: ${_currentOwner?.fullName}');
        print('   Email: ${_currentOwner?.email}');
        print('   KYC Status: ${_currentOwner?.kycStatus}');
        print('   Phone: ${_currentOwner?.phoneNumber}');
        return {
          'success': true,
          'message': 'Data loaded from space_owners',
          'source': 'space_owners',
          'owner': _currentOwner,
        };
      }

      // If not in space_owners, check pending_owners
      final pendingDoc =
          await _firestore.collection('pending_owners').doc(uid).get();

      if (pendingDoc.exists) {
        final data = pendingDoc.data()!;
        _currentOwner = SpaceOwner.fromJson(data);
        notifyListeners();
        print('✅ Owner data loaded from pending_owners');
        print('   Name: ${_currentOwner?.fullName}');
        print('   Email: ${_currentOwner?.email}');
        print('   KYC Status: ${_currentOwner?.kycStatus}');
        print('   Phone: ${_currentOwner?.phoneNumber}');
        return {
          'success': true,
          'message': 'Data loaded from pending_owners',
          'source': 'pending_owners',
          'owner': _currentOwner,
        };
      }

      print('❌ Owner data not found in either space_owners or pending_owners');
      print('   UID searched: $uid');
      return {'success': false, 'message': 'Owner data not found'};
    } catch (e) {
      print('❌ Error loading owner data: $e');
      return {'success': false, 'message': 'Failed to load data: $e'};
    }
  }

  // Reset password
  Future<Map<String, dynamic>> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return {'success': true, 'message': 'Password reset email sent'};
    } on FirebaseAuthException catch (e) {
      String message = 'Failed to send reset email';

      if (e.code == 'user-not-found') {
        message = 'No user found with this email';
      } else if (e.code == 'invalid-email') {
        message = 'Invalid email address';
      }

      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'Failed to send reset email: $e'};
    }
  }

  // Check if user is space owner
  Future<bool> isSpaceOwner() async {
    if (_auth.currentUser == null) return false;

    final uid = _auth.currentUser!.uid;
    final doc = await _firestore.collection('space_owners').doc(uid).get();
    return doc.exists;
  }

  // Get current KYC status
  KYCStatus? get kycStatus => _currentOwner?.kycStatus;

  // Check if KYC is approved
  bool get isKycApproved => _currentOwner?.kycStatus == KYCStatus.approved;

  // Check if KYC is submitted
  bool get isKycSubmitted => _currentOwner?.kycStatus == KYCStatus.submitted;
}
