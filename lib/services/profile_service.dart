import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'image_service.dart';

class ProfileService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ImageService _imageService = ImageService();

  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      print('Error getting user profile: $e');
      return null;
    }
  }

  Future<void> updateUserProfile({
    required String userId,
    required String username,
    String? phoneNumber,
    List<String>? vehicleNumbers,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'username': username,
        'phoneNumber': phoneNumber,
        'updatedAt': FieldValue.serverTimestamp(),
        'email': _auth.currentUser?.email,
        'uid': userId,
      };

      // 1. Update users collection (initial update)
      await _firestore.collection('users').doc(userId).set(
            updateData,
            SetOptions(merge: true),
          );

      // 2. Also update space_owners collection if user is a space owner
      final spaceOwnerDoc =
          await _firestore.collection('space_owners').doc(userId).get();
      if (spaceOwnerDoc.exists) {
        await _firestore.collection('space_owners').doc(userId).update({
          'fullName': username,
          'phoneNumber': phoneNumber,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Updated space_owners collection for user: $userId');
      }

      // 3. Also update pending_owners collection if user is pending
      final pendingOwnerDoc =
          await _firestore.collection('pending_owners').doc(userId).get();
      if (pendingOwnerDoc.exists) {
        await _firestore.collection('pending_owners').doc(userId).update({
          'fullName': username,
          'phoneNumber': phoneNumber,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Updated pending_owners collection for user: $userId');
      }

      // 4. Update vehicle numbers if provided
      if (vehicleNumbers != null) {
        updateData['vehicleNumbers'] = vehicleNumbers;
        if (vehicleNumbers.isNotEmpty) {
          updateData['primaryVehicleNumber'] = vehicleNumbers.first;
        }
      }

      // 5. Final update to users collection with vehicle data (including any vehicle numbers)
      await _firestore
          .collection('users')
          .doc(userId)
          .set(updateData, SetOptions(merge: true));

      notifyListeners();
    } catch (e) {
      print('Error updating profile: $e');
      throw Exception('Failed to update profile: $e');
    }
  }

  Future<String> updateProfilePicture(
      File imageFile, BuildContext context) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      // Save image locally
      final String imagePath =
          await _imageService.saveProfileImageLocally(imageFile);

      // Convert image to base64 for Firestore
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      // Update space_owners collection if user is a space owner
      final spaceOwnerDoc =
          await _firestore.collection('space_owners').doc(user.uid).get();
      if (spaceOwnerDoc.exists) {
        await _firestore.collection('space_owners').doc(user.uid).update({
          'kycData.livePhoto': base64Image,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Updated profile photo in space_owners collection');
      }

      // Update pending_owners collection if user is pending
      final pendingOwnerDoc =
          await _firestore.collection('pending_owners').doc(user.uid).get();
      if (pendingOwnerDoc.exists) {
        await _firestore.collection('pending_owners').doc(user.uid).update({
          'kycData.livePhoto': base64Image,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Updated profile photo in pending_owners collection');
      }

      notifyListeners();
      return imagePath;
    } catch (e) {
      print('Error updating profile picture: $e');
      _showErrorSnackBar(context, 'Failed to update profile picture: $e');
      throw Exception('Failed to update profile picture: $e');
    }
  }

  Future<void> removeProfilePicture() async {
    try {
      await _imageService.deleteLocalProfilePicture();
      notifyListeners();
    } catch (e) {
      print('Error removing profile picture: $e');
      throw Exception('Failed to remove profile picture: $e');
    }
  }

  Future<File?> getProfilePicture() async {
    try {
      return await _imageService.getProfilePicture();
    } catch (e) {
      print('Error getting profile picture: $e');
      return null;
    }
  }

  Future<bool> profilePictureExists() async {
    try {
      return await _imageService.profilePictureExists();
    } catch (e) {
      print('Error checking profile picture existence: $e');
      return false;
    }
  }

  Stream<DocumentSnapshot> getUserProfileStream(String userId) {
    return _firestore.collection('users').doc(userId).snapshots();
  }

  Future<File?> pickImageFromGallery(BuildContext context) async {
    try {
      return await _imageService.pickImageFromGallery(context);
    } catch (e) {
      print('Error picking image from gallery: $e');
      return null;
    }
  }

  Future<File?> takePhotoWithCamera(BuildContext context) async {
    try {
      return await _imageService.takePhotoWithCamera(context);
    } catch (e) {
      print('Error taking photo with camera: $e');
      return null;
    }
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
