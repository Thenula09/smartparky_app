import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SpaceOwner {
  final String uid;
  final String email;
  final String fullName;
  final String? phoneNumber;
  final String? profileImageUrl;
  final String? address;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // KYC Details
  final KYCDetails? kycDetails;
  final KYCStatus kycStatus;

  SpaceOwner({
    required this.uid,
    required this.email,
    required this.fullName,
    this.phoneNumber,
    this.profileImageUrl,
    this.address,
    required this.createdAt,
    this.updatedAt,
    this.kycDetails,
    this.kycStatus = KYCStatus.pending,
  });

  // Convert to Map for JSON serialization
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'profileImageUrl': profileImageUrl,
      'address': address,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'kycDetails': kycDetails?.toJson(),
      'kycStatus': kycStatus.name,
    };
  }

  // Create from JSON
  factory SpaceOwner.fromJson(Map<String, dynamic> json) {
    final kycData = json['kycDetails'];
    KYCDetails? kycDetailsObject;

    if (kycData != null && kycData is Map<String, dynamic>) {
      try {
        kycDetailsObject = KYCDetails.fromJson(kycData);
      } catch (e) {
        debugPrint('Error parsing KYC details: $e');
        kycDetailsObject = null;
      }
    }

    return SpaceOwner(
      uid: json['uid'] ?? '',
      email: json['email'] ?? '',
      fullName: json['fullName'] ?? '',
      phoneNumber: json['phoneNumber'] ?? '',
      profileImageUrl: json['profileImageUrl'],
      address: json['address'],
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : json['createdAt'] is String
              ? DateTime.parse(json['createdAt'] as String)
              : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? json['updatedAt'] is Timestamp
              ? (json['updatedAt'] as Timestamp).toDate()
              : json['updatedAt'] is String
                  ? DateTime.parse(json['updatedAt'] as String)
                  : DateTime.now()
          : null,
      kycDetails: kycDetailsObject,
      kycStatus: KYCStatus.values.firstWhere(
        (e) => e.name == json['kycStatus'],
        orElse: () => KYCStatus.pending,
      ),
    );
  }

  // Copy with method for updates
  SpaceOwner copyWith({
    String? fullName,
    String? phoneNumber,
    String? profileImageUrl,
    String? address,
    DateTime? updatedAt,
    KYCDetails? kycDetails,
    KYCStatus? kycStatus,
  }) {
    return SpaceOwner(
      uid: uid,
      email: email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      address: address ?? this.address,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      kycDetails: kycDetails ?? this.kycDetails,
      kycStatus: kycStatus ?? this.kycStatus,
    );
  }
}

class KYCDetails {
  final String nicNumber;
  final String nicFrontImageUrl;
  final String nicBackImageUrl;
  final String bankName;
  final String accountNumber;
  final String accountHolderName;
  final String branchCode;
  final DateTime submittedAt;
  final String? rejectionReason;

  KYCDetails({
    required this.nicNumber,
    required this.nicFrontImageUrl,
    required this.nicBackImageUrl,
    required this.bankName,
    required this.accountNumber,
    required this.accountHolderName,
    required this.branchCode,
    required this.submittedAt,
    this.rejectionReason,
  });

  Map<String, dynamic> toJson() {
    return {
      'nicNumber': nicNumber,
      'nicFrontImageUrl': nicFrontImageUrl,
      'nicBackImageUrl': nicBackImageUrl,
      'bankName': bankName,
      'accountNumber': accountNumber,
      'accountHolderName': accountHolderName,
      'branchCode': branchCode,
      'submittedAt': submittedAt.toIso8601String(),
      'rejectionReason': rejectionReason,
    };
  }

  factory KYCDetails.fromJson(Map<String, dynamic> json) {
    return KYCDetails(
      nicNumber: json['nicNumber'] ?? '',
      nicFrontImageUrl: json['nicFrontImageUrl'] ?? '',
      nicBackImageUrl: json['nicBackImageUrl'] ?? '',
      bankName: json['bankName'] ?? '',
      accountNumber: json['accountNumber'] ?? '',
      accountHolderName: json['accountHolderName'] ?? '',
      branchCode: json['branchCode'] ?? '',
      submittedAt: DateTime.parse(
          json['submittedAt'] ?? DateTime.now().toIso8601String()),
      rejectionReason: json['rejectionReason'],
    );
  }
}

enum KYCStatus {
  pending,
  submitted,
  approved,
  rejected,
}
