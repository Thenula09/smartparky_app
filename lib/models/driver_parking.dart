import 'package:cloud_firestore/cloud_firestore.dart';

class DriverParking {
  final String id;
  final String driverId;
  final String vehicleNumber;
  final String vehicleType;
  final String location;
  final double? latitude;
  final double? longitude;
  final String status; // 'pending', 'parked', 'completed'
  final DateTime createdAt;
  final DateTime? updatedAt;

  DriverParking({
    required this.id,
    required this.driverId,
    required this.vehicleNumber,
    required this.vehicleType,
    required this.location,
    this.latitude,
    this.longitude,
    required this.status,
    required this.createdAt,
    this.updatedAt,
  });

  factory DriverParking.fromFirestore(Map<String, dynamic> data, String id) {
    return DriverParking(
      id: id,
      driverId: data['driverId'] ?? '',
      vehicleNumber: data['vehicleNumber'] ?? '',
      vehicleType: data['vehicleType'] ?? 'car',
      location: data['location'] ?? '',
      latitude: data['latitude'],
      longitude: data['longitude'],
      status: data['status'] ?? 'pending',
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null 
          ? (data['updatedAt'] as Timestamp).toDate() 
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'driverId': driverId,
      'vehicleNumber': vehicleNumber,
      'vehicleType': vehicleType,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : FieldValue.serverTimestamp(),
    };
  }
}