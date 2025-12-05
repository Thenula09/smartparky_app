import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id;
  final String driverId;
  final String parkingSpotId;
  final String vehicleNumber;
  final String vehicleType;
  final String spotName;
  final String location;
  final int hours;
  final double totalAmount;
  final double holdAmount;
  final String status; // 'pending', 'confirmed', 'active', 'completed', 'cancelled', 'no_show'
  final DateTime createdAt;
  final DateTime? startTime;
  final DateTime? endTime;
  final String? qrCode;
  final String? paymentId;
  final DateTime? holdExpiryTime;
  final bool? holdReturned;
  final DateTime? holdReturnedAt;
  final double? actualHours;
  final double? finalAmount;

  Booking({
    required this.id,
    required this.driverId,
    required this.parkingSpotId,
    required this.vehicleNumber,
    required this.vehicleType,
    required this.spotName,
    required this.location,
    required this.hours,
    required this.totalAmount,
    required this.holdAmount,
    required this.status,
    required this.createdAt,
    this.startTime,
    this.endTime,
    this.qrCode,
    this.paymentId,
    this.holdExpiryTime,
    this.holdReturned,
    this.holdReturnedAt,
    this.actualHours,
    this.finalAmount,
  });

  factory Booking.fromFirestore(Map<String, dynamic> data, String id) {
    return Booking(
      id: id,
      driverId: data['driverId'] ?? '',
      parkingSpotId: data['parkingSpotId'] ?? '',
      vehicleNumber: data['vehicleNumber'] ?? '',
      vehicleType: data['vehicleType'] ?? 'car',
      spotName: data['spotName'] ?? '',
      location: data['location'] ?? '',
      hours: data['hours'] ?? 1,
      totalAmount: data['totalAmount']?.toDouble() ?? 0.0,
      holdAmount: data['holdAmount']?.toDouble() ?? 500.0,
      status: data['status'] ?? 'pending',
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      startTime: data['startTime'] != null 
          ? (data['startTime'] as Timestamp).toDate() 
          : null,
      endTime: data['endTime'] != null 
          ? (data['endTime'] as Timestamp).toDate() 
          : null,
      qrCode: data['qrCode'],
      paymentId: data['paymentId'],
      holdExpiryTime: data['holdExpiryTime'] != null 
          ? (data['holdExpiryTime'] as Timestamp).toDate() 
          : null,
      holdReturned: data['holdReturned'] ?? false,
      holdReturnedAt: data['holdReturnedAt'] != null 
          ? (data['holdReturnedAt'] as Timestamp).toDate() 
          : null,
      actualHours: data['actualHours']?.toDouble(),
      finalAmount: data['finalAmount']?.toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'driverId': driverId,
      'parkingSpotId': parkingSpotId,
      'vehicleNumber': vehicleNumber,
      'vehicleType': vehicleType,
      'spotName': spotName,
      'location': location,
      'hours': hours,
      'totalAmount': totalAmount,
      'holdAmount': holdAmount,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'qrCode': qrCode,
      'paymentId': paymentId,
      'holdExpiryTime': holdExpiryTime != null ? Timestamp.fromDate(holdExpiryTime!) : null,
      'holdReturned': holdReturned,
      'holdReturnedAt': holdReturnedAt != null ? Timestamp.fromDate(holdReturnedAt!) : null,
      'actualHours': actualHours,
      'finalAmount': finalAmount,
    };
  }
}