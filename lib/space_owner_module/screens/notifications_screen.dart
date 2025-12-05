import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification_item.dart';
import '../services/booking_service.dart';
import '../widgets/notification_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final BookingService _bookingService = BookingService();
  late Stream<QuerySnapshot> _notificationsStream;

  @override
  void initState() {
    super.initState();
    _notificationsStream = _bookingService.getPendingBookingNotifications();
  }

  void _removeNotification(String id) {
    // Remove from driver_bookings collection
    FirebaseFirestore.instance.collection('driver_bookings').doc(id).delete();
  }

  void _acceptBooking(NotificationItem notification) async {
    if (notification.notificationId == null) return;

    final result =
        await _bookingService.acceptBooking(notification.notificationId!);
    if (result['success'] == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Booking accepted! It will appear in My Bookings.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '❌ Failed to accept: ${result['message'] ?? 'Unknown error'}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _cancelBooking(NotificationItem notification) async {
    if (notification.notificationId == null) return;

    final result =
        await _bookingService.cancelBooking(notification.notificationId!);
    if (result['success'] == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('❌ Booking rejected! It will appear in Cancelled tab.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '❌ Failed to reject: ${result['message'] ?? 'Unknown error'}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Notifications'),
        backgroundColor: const Color(0xFF11998E),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          StreamBuilder<QuerySnapshot>(
            stream: _notificationsStream,
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                return TextButton(
                  onPressed: () {
                    // Clear all pending notifications from driver_bookings
                    final currentUserId =
                        FirebaseAuth.instance.currentUser?.uid;
                    if (currentUserId != null) {
                      for (var doc in snapshot.data!.docs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final slotId = data['slotId'] as String?;
                        if (slotId != null) {
                          final parts = slotId.split('_');
                          final spaceowner =
                              parts.isNotEmpty ? parts.first : '';
                          if (spaceowner == currentUserId) {
                            FirebaseFirestore.instance
                                .collection('driver_bookings')
                                .doc(doc.id)
                                .delete();
                          }
                        }
                      }
                    }
                  },
                  child: const Text(
                    'Clear All',
                    style: TextStyle(color: Colors.white),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF11998E),
              Color(0xFF38EF7D),
            ],
          ),
        ),
        // StreamBuilder for live data from driver_bookings collection
        child: StreamBuilder<QuerySnapshot>(
          stream: _notificationsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(color: Colors.white),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              print('❌ [NOTIFICATION] No data in snapshot');
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 80,
                      color: Colors.white.withOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No pending bookings',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            }

            print(
                '✅ [NOTIFICATION] Snapshot has ${snapshot.data!.docs.length} documents');

            // Filter bookings by current space owner using slotId
            final currentUserId = FirebaseAuth.instance.currentUser?.uid;
            print('🔍 [NOTIFICATION] Current user ID: $currentUserId');

            // Filter bookings by matching slotId prefix with current user ID
            final filteredDocs = snapshot.data!.docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final slotId = data['slotId'] as String?;
              if (slotId == null) return false;

              // Extract spaceowner from slotId format: {spaceowner}_{vehicleType}_{slotNumber}
              final parts = slotId.split('_');
              final spaceowner = parts.isNotEmpty ? parts.first : '';
              final matches = spaceowner == currentUserId;

              if (!matches) {
                print(
                    '⏩ [NOTIFICATION] Skipping doc ${doc.id} - slotId: $slotId, owner: $spaceowner');
              }

              return matches;
            }).toList();

            print(
                '📊 [NOTIFICATION] Filtered docs count: ${filteredDocs.length}');

            if (filteredDocs.isEmpty) {
              print('⚠️ [NOTIFICATION] Filtered docs is empty');
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 80,
                      color: Colors.white.withOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No pending bookings for your spaces',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredDocs.length,
              itemBuilder: (context, index) {
                final doc = filteredDocs[index];
                final data = doc.data() as Map<String, dynamic>;
                final slotId = data['slotId'] as String? ?? 'Unknown';
                final driverName =
                    data['driverName'] as String? ?? 'Unknown Driver';
                final vehicleNumber = data['vehicleNumber'] as String? ?? 'N/A';
                final vehicleType = data['vehicleType'] as String? ?? 'N/A';

                // Debug: Print all booking data
                print('📋 [NOTIFICATION] Booking data for ${doc.id}:');
                print('   Customer: $driverName');
                print('   Vehicle: $vehicleNumber ($vehicleType)');
                print('   Slot ID: $slotId');
                print('   All fields: ${data.keys.toList()}');

                // Extract slot number from slotId (format: spaceowner_uid_vehicleType_slotNumber)
                final slotParts = slotId.split('_');
                final slotNumber =
                    slotParts.length >= 3 ? slotParts.last : slotId;

                // Get booking time
                final bookingTime = data['createdAt'] != null
                    ? (data['createdAt'] as Timestamp).toDate()
                    : DateTime.now();

                final notification = NotificationItem(
                  id: doc.id,
                  title: 'New Booking Request',
                  message: '$driverName requested parking',
                  time: bookingTime,
                  type: NotificationType.newBooking,
                  notificationId: doc.id,
                  customerName: driverName,
                  vehicleType: vehicleType,
                  slotNumber: slotNumber,
                  bookingTime: bookingTime,
                  vehicleNumber: vehicleNumber,
                );

                return Dismissible(
                  key: Key(notification.id),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) =>
                      _removeNotification(notification.notificationId!),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.delete,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  child: NotificationCard(
                    notification: notification,
                    onTap: () {},
                    onAccept: () => _acceptBooking(notification),
                    onCancel: () => _cancelBooking(notification),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
} // <--- This closing brace was missing, causing the error.
