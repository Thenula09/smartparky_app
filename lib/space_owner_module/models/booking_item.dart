class BookingItem {
  final String id;
  final String customerName;
  final String customerPhone;
  final String spaceId;
  final DateTime bookingTime;
  final int duration; // in hours
  final double amount;
  final BookingStatus status;

  BookingItem({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.spaceId,
    required this.bookingTime,
    required this.duration,
    required this.amount,
    required this.status,
  });
}

enum BookingStatus {
  now, // Currently active
  booking, // Booked
  cancelled, // Cancelled
}
