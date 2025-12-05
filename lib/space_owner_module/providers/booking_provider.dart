import 'package:flutter/material.dart';
import '../models/booking_item.dart';
import '../services/booking_service.dart';

class BookingProvider extends ChangeNotifier {
  final BookingService _bookingService = BookingService();
  List<BookingItem> _bookings = [
    BookingItem(
      id: '1',
      customerName: 'John Doe',
      customerPhone: '+94 77 123 4567',
      spaceId: 'Space A',
      bookingTime: DateTime.now().subtract(const Duration(minutes: 30)),
      duration: 2,
      amount: 500.00,
      status: BookingStatus.now,
    ),
    BookingItem(
      id: '2',
      customerName: 'Sarah Smith',
      customerPhone: '+94 71 987 6543',
      spaceId: 'Space B',
      bookingTime: DateTime.now().subtract(const Duration(hours: 5)),
      duration: 3,
      amount: 750.00,
      status: BookingStatus.booking,
    ),
    BookingItem(
      id: '3',
      customerName: 'Mike Johnson',
      customerPhone: '+94 76 555 4321',
      spaceId: 'Space C',
      bookingTime: DateTime.now().subtract(const Duration(days: 1)),
      duration: 1,
      amount: 250.00,
      status: BookingStatus.cancelled,
    ),
  ];

  List<BookingItem> get bookings => _bookings;

  Future<void> loadBookings() async {
    // Simulate loading bookings from a service.
    // In a real app, this would fetch data from Firestore via BookingService.
    await Future.delayed(const Duration(seconds: 1));
    // The initial list `_bookings` is used as sample data.
    notifyListeners();
  }

  Future<Map<String, dynamic>> sendBookingNotification({
    required String customerName,
    required String vehicleType,
    required String slotNumber,
    required DateTime bookingTime,
    required int duration,
    required double amount,
  }) async {
    return await _bookingService.sendBookingNotification(
      customerName: customerName,
      vehicleType: vehicleType,
      slotNumber: slotNumber,
      bookingTime: bookingTime,
      duration: duration,
      amount: amount,
    );
  }

  Future<Map<String, dynamic>> acceptBooking(String notificationId) async {
    return await _bookingService.acceptBooking(notificationId);
  }

  Future<Map<String, dynamic>> cancelBooking(String notificationId) async {
    return await _bookingService.cancelBooking(notificationId);
  }

  void addBooking(BookingItem booking) {
    _bookings.add(booking);
    notifyListeners();
  }
}
