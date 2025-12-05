import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

class LocalStorageService {
  static const String _keyPendingOwner = 'pending_owner_data';
  static const String _keyIsRegistered = 'is_registered';

  // Save pending owner data to device
  Future<bool> savePendingOwner({
    required String email,
    required String password,
    required String fullName,
    String? phoneNumber,
    String? address,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Hash password for security
      final hashedPassword = _hashPassword(password);

      final ownerData = {
        'email': email,
        'password': hashedPassword,
        'fullName': fullName,
        'phoneNumber': phoneNumber ?? '',
        'address': address ?? '',
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'pending_kyc_submission',
      };

      final jsonData = json.encode(ownerData);
      await prefs.setString(_keyPendingOwner, jsonData);
      await prefs.setBool(_keyIsRegistered, true);

      print('✅ Pending owner data saved to device');
      return true;
    } catch (e) {
      print('❌ Error saving pending owner: $e');
      return false;
    }
  }

  // Get pending owner data from device
  Future<Map<String, dynamic>?> getPendingOwner() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonData = prefs.getString(_keyPendingOwner);

      if (jsonData == null) {
        return null;
      }

      return json.decode(jsonData) as Map<String, dynamic>;
    } catch (e) {
      print('❌ Error getting pending owner: $e');
      return null;
    }
  }

  // Check if user is registered locally
  Future<bool> isRegistered() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyIsRegistered) ?? false;
    } catch (e) {
      return false;
    }
  }

  // Verify password
  Future<bool> verifyPassword(String inputPassword) async {
    try {
      final ownerData = await getPendingOwner();
      if (ownerData == null) return false;

      final storedPassword = ownerData['password'] as String;
      final hashedInput = _hashPassword(inputPassword);

      return storedPassword == hashedInput;
    } catch (e) {
      print('❌ Error verifying password: $e');
      return false;
    }
  }

  // Update KYC status in local storage
  Future<bool> updateKycStatus(String status) async {
    try {
      final ownerData = await getPendingOwner();
      if (ownerData == null) return false;

      ownerData['status'] = status;
      ownerData['updatedAt'] = DateTime.now().toIso8601String();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyPendingOwner, json.encode(ownerData));

      return true;
    } catch (e) {
      print('❌ Error updating KYC status: $e');
      return false;
    }
  }

  // Clear pending owner data (after approval)
  Future<bool> clearPendingOwner() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyPendingOwner);
      await prefs.remove(_keyIsRegistered);
      print('✅ Pending owner data cleared');
      return true;
    } catch (e) {
      print('❌ Error clearing pending owner: $e');
      return false;
    }
  }

  // Hash password using SHA256
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Save KYC data locally
  Future<bool> saveKycData(Map<String, dynamic> kycData) async {
    try {
      final ownerData = await getPendingOwner();
      if (ownerData == null) return false;

      ownerData['kycData'] = kycData;
      ownerData['updatedAt'] = DateTime.now().toIso8601String();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyPendingOwner, json.encode(ownerData));

      return true;
    } catch (e) {
      print('❌ Error saving KYC data: $e');
      return false;
    }
  }
}
