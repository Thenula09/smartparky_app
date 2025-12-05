import 'package:cloud_firestore/cloud_firestore.dart';

class SpaceOwnerNotification {
  final String id;
  final String spaceOwnerId;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool read;
  final String? paymentMethod;
  final double? amount;
  final String? bookingId;
  final String? driverName;

  SpaceOwnerNotification({
    required this.id,
    required this.spaceOwnerId,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.read,
    this.paymentMethod,
    this.amount,
    this.bookingId,
    this.driverName,
  });

  factory SpaceOwnerNotification.fromFirestore(
    DocumentSnapshot doc,
    Map<String, dynamic> data,
  ) {
    return SpaceOwnerNotification(
      id: doc.id,
      spaceOwnerId: data['spaceOwnerId'] ?? '',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      read: data['read'] ?? false,
      paymentMethod: data['paymentMethod'],
      amount: (data['amount'] as num?)?.toDouble(),
      bookingId: data['bookingId'],
      driverName: data['driverName'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'spaceOwnerId': spaceOwnerId,
      'title': title,
      'message': message,
      'createdAt': Timestamp.fromDate(createdAt),
      'read': read,
      'paymentMethod': paymentMethod,
      'amount': amount,
      'bookingId': bookingId,
      'driverName': driverName,
    };
  }
}
