import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../models/booking_item.dart';
import '../models/notification_item.dart';
import '../providers/booking_provider.dart';
import '../services/booking_service.dart';
import 'notification_card.dart';

class RecentNotifications extends StatefulWidget {
  final int limit;

  const RecentNotifications({super.key, this.limit = 0});

  @override
  State<RecentNotifications> createState() => _RecentNotificationsState();
}

class _RecentNotificationsState extends State<RecentNotifications> {
  final BookingService _bookingService = BookingService();
  late Stream<QuerySnapshot> _notificationsStream;

  @override
  void initState() {
    super.initState();
    _notificationsStream = _bookingService.getPendingBookingNotifications();
  }

  void _removeNotification(String id) {
    FirebaseFirestore.instance
        .collection('booking_notifications')
        .doc(id)
        .delete();
  }

  void _acceptBooking(NotificationItem notification) async {
    if (notification.notificationId == null) return;

    final bookingProvider =
        Provider.of<BookingProvider>(context, listen: false);
    final result =
        await bookingProvider.acceptBooking(notification.notificationId!);

    if (result['success'] == true && mounted) {
      final data = (await FirebaseFirestore.instance
              .collection('booking_notifications')
              .doc(notification.notificationId!)
              .get())
          .data();

      final bookingItem = BookingItem(
        id: notification.notificationId!,
        customerName: notification.customerName ?? 'Unknown',
        customerPhone: data?['customerPhone'] ?? '+94 77 123 4567',
        spaceId: notification.slotNumber ?? 'Unknown',
        bookingTime: notification.bookingTime ?? DateTime.now(),
        duration: data?['duration'] ?? 0,
        amount: (data?['amount'] as num?)?.toDouble() ?? 0.0,
        status: BookingStatus.booking,
      );
      bookingProvider.addBooking(bookingItem);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking accepted')),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Failed to accept booking: ${result['message'] ?? 'Unknown error'}')),
      );
    }
  }

  void _cancelBooking(NotificationItem notification) async {
    if (notification.notificationId == null) return;

    final bookingProvider =
        Provider.of<BookingProvider>(context, listen: false);
    final result =
        await bookingProvider.cancelBooking(notification.notificationId!);

    if (result['success'] == true && mounted) {
      final data = (await FirebaseFirestore.instance
              .collection('booking_notifications')
              .doc(notification.notificationId!)
              .get())
          .data();

      final bookingItem = BookingItem(
        id: notification.notificationId!,
        customerName: notification.customerName ?? 'Unknown',
        customerPhone: data?['customerPhone'] ?? '+94 77 123 4567',
        spaceId: notification.slotNumber ?? 'Unknown',
        bookingTime: notification.bookingTime ?? DateTime.now(),
        duration: data?['duration'] ?? 0,
        amount: (data?['amount'] as num?)?.toDouble() ?? 0.0,
        status: BookingStatus.cancelled,
      );
      bookingProvider.addBooking(bookingItem);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking cancelled')),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Failed to cancel booking: ${result['message'] ?? 'Unknown error'}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _notificationsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No new notifications.'));
        }

        var docs = snapshot.data!.docs;
        if (widget.limit > 0 && docs.length > widget.limit) {
          docs = docs.take(widget.limit).toList();
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final notification = NotificationItem(
              id: docs[index].id,
              title: 'New Booking',
              message:
                  '${data['customerName'] ?? 'Unknown'} booked ${data['slotNumber'] ?? 'Unknown'}',
              time: data['createdAt'] != null
                  ? (data['createdAt'] as Timestamp).toDate()
                  : DateTime.now(),
              type: NotificationType.newBooking,
              notificationId: docs[index].id,
              customerName: data['customerName'],
              vehicleType: data['vehicleType'],
              slotNumber: data['slotNumber'],
              bookingTime: data['bookingTime'] != null
                  ? (data['bookingTime'] as Timestamp).toDate()
                  : null,
            );

            return Dismissible(
              key: Key(notification.id),
              direction: DismissDirection.horizontal,
              onDismissed: (_) => _removeNotification(notification.id),
              background: Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 20),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              secondaryBackground: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              child: NotificationCard(
                notification: notification,
                onTap: () {}, // Can add navigation to details screen
                onAccept: () => _acceptBooking(notification),
                onCancel: () => _cancelBooking(notification),
              ),
            );
          },
        );
      },
    );
  }
}
