import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/booking_notification.dart';

class NotificationService {
  static const String baseUrl =
      'https://your-api-endpoint.com'; // Replace with actual API URL

  Future<void> sendBookingNotification(BookingNotification notification) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/notifications/booking'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(notification.toJson()),
      );

      if (response.statusCode == 200) {
        print('Booking notification sent successfully');
      } else {
        throw Exception('Failed to send booking notification');
      }
    } catch (e) {
      print('Error sending booking notification: $e');
      rethrow;
    }
  }

  Future<List<BookingNotification>> getBookingNotifications() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/notifications/booking'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => BookingNotification.fromJson(json)).toList();
      } else {
        throw Exception('Failed to fetch booking notifications');
      }
    } catch (e) {
      print('Error fetching booking notifications: $e');
      rethrow;
    }
  }
}
