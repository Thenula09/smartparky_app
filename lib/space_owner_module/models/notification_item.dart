class NotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime time;
  final NotificationType type;
  bool isRead;
  final String? notificationId; // For booking notifications
  final String? customerName;
  final String? vehicleType;
  final String? vehicleNumber;
  final String? slotNumber;
  final DateTime? bookingTime;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.type,
    this.isRead = false,
    this.notificationId,
    this.customerName,
    this.vehicleType,
    this.vehicleNumber,
    this.slotNumber,
    this.bookingTime,
  });
}

enum NotificationType {
  spaceAvailable,
  paymentReceived,
  newBooking,
  general,
}
