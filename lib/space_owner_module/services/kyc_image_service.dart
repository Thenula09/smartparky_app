import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class KycImageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Convert image to base64 string
  Future<String?> imageToBase64(File imageFile, String imageName) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64String = base64Encode(bytes);
      print('✅ Encoded $imageName to base64 (${base64String.length} chars)');
      return base64String;
    } catch (e) {
      print('❌ Error encoding $imageName: $e');
      return null;
    }
  }

  // Save KYC step data to Firestore
  Future<bool> saveKycStepData({
    required Map<String, dynamic> stepData,
    required int stepNumber,
  }) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        print('❌ No user logged in');
        return false;
      }

      final uid = currentUser.uid;

      // Update the pending_owners document with step data
      // Use set with merge to create if doesn't exist
      await _firestore.collection('pending_owners').doc(uid).set({
        'kycStep${stepNumber}Data': stepData,
        'kycCurrentStep': stepNumber,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('✅ KYC Step $stepNumber data saved successfully');
      return true;
    } catch (e) {
      print('❌ Error saving KYC step data: $e');
      return false;
    }
  }

  // Get saved KYC step data
  Future<Map<String, dynamic>?> getKycStepData(int stepNumber) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return null;
      }

      final uid = currentUser.uid;
      final doc = await _firestore.collection('pending_owners').doc(uid).get();

      if (!doc.exists) {
        return null;
      }

      return doc.data()?['kycStep${stepNumber}Data'];
    } catch (e) {
      print('❌ Error getting KYC step data: $e');
      return null;
    }
  }

  // Convert multiple images to base64
  Future<List<String>> convertMultipleImages(List<File> images) async {
    final List<String> base64Images = [];

    for (int i = 0; i < images.length; i++) {
      final base64 = await imageToBase64(images[i], 'image_$i.jpg');
      if (base64 != null) {
        base64Images.add(base64);
      }
    }

    return base64Images;
  }
}
