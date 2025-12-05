import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'permission_service.dart';

class ImageService {
  final ImagePicker _imagePicker = ImagePicker();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<Directory> get _localDirectory async {
    final directory = await getApplicationDocumentsDirectory();
    return directory;
  }

  Future<File> _getLocalImageFile() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');
    
    final directory = await _localDirectory;
    return File('${directory.path}/profile_${user.uid}.jpg');
  }

  Future<bool> localProfilePictureExists() async {
    try {
      final file = await _getLocalImageFile();
      return await file.exists();
    } catch (e) {
      print('Error checking local profile picture: $e');
      return false;
    }
  }

  Future<File?> pickImageFromGallery(BuildContext context) async {
    try {
      final hasPermission = await PermissionService.hasImagePickPermissions(context);
      if (!hasPermission) {
        return null;
      }

      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );

      if (image != null) {
        print('Image picked from gallery: ${image.path}');
        return File(image.path);
      }
      return null;
    } catch (e) {
      print('Error picking image from gallery: $e');
      _showErrorSnackBar(context, 'Failed to pick image from gallery');
      return null;
    }
  }

  Future<File?> takePhotoWithCamera(BuildContext context) async {
    try {
      final hasPermission = await PermissionService.hasImagePickPermissions(context);
      if (!hasPermission) {
        return null;
      }

      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );

      if (image != null) {
        print('Image taken with camera: ${image.path}');
        return File(image.path);
      }
      return null;
    } catch (e) {
      print('Error taking photo with camera: $e');
      _showErrorSnackBar(context, 'Failed to take photo with camera');
      return null;
    }
  }

  Future<String> saveProfileImageLocally(File imageFile) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      final File localFile = await _getLocalImageFile();
      
      // Read the image file
      final bytes = await imageFile.readAsBytes();
      
      // Write to local file
      await localFile.writeAsBytes(bytes);
      
      print('Profile image saved locally: ${localFile.path}');

      // Update Firestore to indicate profile picture exists
      await _firestore.collection('users').doc(user.uid).set({
        'hasLocalProfilePicture': true,
        'profilePictureUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return localFile.path;
    } catch (e) {
      print('Error saving image locally: $e');
      throw Exception('Failed to save image locally: $e');
    }
  }

  Future<File?> getLocalProfilePicture() async {
    try {
      final file = await _getLocalImageFile();
      if (await file.exists()) {
        print('Local profile picture found: ${file.path}');
        return file;
      }
      print('Local profile picture not found');
      return null;
    } catch (e) {
      print('Error getting local profile picture: $e');
      return null;
    }
  }

  Future<File?> getProfilePicture() async {
    return await getLocalProfilePicture();
  }

  Future<bool> profilePictureExists() async {
    return await localProfilePictureExists();
  }

  Future<void> deleteLocalProfilePicture() async {
    try {
      final file = await _getLocalImageFile();
      if (await file.exists()) {
        await file.delete();
        print('Local profile picture deleted');
      }

      final user = _auth.currentUser;
      if (user != null) {
        await _firestore.collection('users').doc(user.uid).update({
          'hasLocalProfilePicture': FieldValue.delete(),
          'profilePictureUpdatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Error deleting local profile picture: $e');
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