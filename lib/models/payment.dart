// models/payment.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Payment {
  final String id;
  final String bookingId;
  final String driverId;
  final double amount;
  final String status; // 'pending', 'completed', 'failed', 'refunded'
  final String paymentMethod; // 'card', 'cash', 'online'
  final DateTime createdAt;
  final DateTime? completedAt;
  final String? transactionId;

  Payment({
    required this.id,
    required this.bookingId,
    required this.driverId,
    required this.amount,
    required this.status,
    required this.paymentMethod,
    required this.createdAt,
    this.completedAt,
    this.transactionId,
  });

  factory Payment.fromFirestore(Map<String, dynamic> data, String id) {
    return Payment(
      id: id,
      bookingId: data['bookingId'] ?? '',
      driverId: data['driverId'] ?? '',
      amount: data['amount']?.toDouble() ?? 0.0,
      status: data['status'] ?? 'pending',
      paymentMethod: data['paymentMethod'] ?? 'card',
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      completedAt: data['completedAt'] != null 
          ? (data['completedAt'] as Timestamp).toDate() 
          : null,
      transactionId: data['transactionId'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'bookingId': bookingId,
      'driverId': driverId,
      'amount': amount,
      'status': status,
      'paymentMethod': paymentMethod,
      'createdAt': Timestamp.fromDate(createdAt),
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'transactionId': transactionId,
    };
  }
}