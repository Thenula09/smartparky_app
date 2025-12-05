import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OwnerNotificationsScreen extends StatelessWidget {
  const OwnerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ownerId = FirebaseAuth.instance.currentUser?.uid;
    
    if (ownerId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: const Center(child: Text('Please login as owner')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('owner_notifications')
            .where('ownerId', isEqualTo: ownerId)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifications = snapshot.data!.docs;

          if (notifications.isEmpty) {
            return const Center(
              child: Text(
                'No notifications',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index].data() as Map<String, dynamic>;
              final title = notification['title'] ?? 'Notification';
              final message = notification['message'] ?? '';
              final amount = notification['amount']?.toDouble();
              final slotId = notification['slotId'] ?? '';
              final isRead = notification['read'] ?? false;
              final createdAt = notification['createdAt']?.toDate();
              final type = notification['type'] ?? '';

              Color? backgroundColor;
              IconData icon;
              
              switch (type) {
                case 'hold_return':
                  backgroundColor = Colors.green.shade50;
                  icon = Icons.account_balance_wallet;
                  break;
                case 'parking_earning':
                  backgroundColor = Colors.blue.shade50;
                  icon = Icons.attach_money;
                  break;
                default:
                  backgroundColor = Colors.grey.shade50;
                  icon = Icons.notifications;
              }

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                color: isRead ? Colors.white : backgroundColor,
                child: ListTile(
                  leading: Icon(
                    icon,
                    color: Colors.green,
                  ),
                  title: Text(
                    title,
                    style: TextStyle(
                      fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(message),
                      if (slotId.isNotEmpty) 
                        Text(
                          'Slot: $slotId',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      if (createdAt != null) 
                        Text(
                          '${_formatTime(createdAt)}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                    ],
                  ),
                  trailing: amount != null 
                      ? Chip(
                          label: Text(
                            'LKR ${amount.toInt()}',
                            style: const TextStyle(color: Colors.white),
                          ),
                          backgroundColor: Colors.green,
                        )
                      : null,
                  onTap: () {
                    // Mark as read
                    notifications[index].reference.update({'read': true});
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}