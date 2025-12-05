import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:smartparky_app/models/space_owner_notification.dart';

class NotificationsSection extends StatelessWidget {
  const NotificationsSection({super.key});

  Color _getNotificationColor(SpaceOwnerNotification notification) {
    // Check notification type first
    if (notification.message.contains('Added') ||
        notification.message.contains('added')) {
      return Colors.green.shade50; // Sale added - green
    } else if (notification.message.contains('Removed') ||
        notification.message.contains('Released')) {
      return Colors.orange.shade50; // Hold released - orange
    }

    // Fallback to payment method colors
    if (notification.paymentMethod == 'cash') {
      return Colors.green.shade50;
    } else if (notification.paymentMethod == 'card') {
      return Colors.blue.shade50;
    }
    return Colors.grey.shade50;
  }

  Color _getBorderColor(SpaceOwnerNotification notification) {
    // Check notification type first
    if (notification.message.contains('Added') ||
        notification.message.contains('added')) {
      return Colors.green; // Sale added - green
    } else if (notification.message.contains('Removed') ||
        notification.message.contains('Released')) {
      return Colors.orange; // Hold released - orange
    }

    // Fallback to payment method colors
    if (notification.paymentMethod == 'cash') {
      return Colors.green;
    } else if (notification.paymentMethod == 'card') {
      return Colors.blue;
    }
    return Colors.grey;
  }

  IconData _getPaymentIcon(SpaceOwnerNotification notification) {
    // Check notification type first
    if (notification.message.contains('Added') ||
        notification.message.contains('added')) {
      return Icons.add_circle; // Sale added
    } else if (notification.message.contains('Removed') ||
        notification.message.contains('Released')) {
      return Icons.remove_circle; // Hold released
    }

    // Fallback to payment method icons
    if (notification.paymentMethod == 'cash') {
      return Icons.money;
    } else if (notification.paymentMethod == 'card') {
      return Icons.credit_card;
    }
    return Icons.payment;
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('space_owner_notifications')
          .where('spaceOwnerId', isEqualTo: userId)
          .where('read', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final notifications = snapshot.data!.docs
            .map((doc) => SpaceOwnerNotification.fromFirestore(
                doc, doc.data() as Map<String, dynamic>))
            .toList();

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Payments',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (notifications.length > 3)
                    TextButton(
                      onPressed: () {
                        // Navigate to all notifications
                      },
                      child: const Text('View All'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: notifications.length > 3 ? 3 : notifications.length,
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  return _buildNotificationCard(context, notification);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotificationCard(
      BuildContext context, SpaceOwnerNotification notification) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: _getBorderColor(notification),
          width: 2,
        ),
      ),
      color: _getNotificationColor(notification),
      child: InkWell(
        onTap: () async {
          // Mark as read
          await FirebaseFirestore.instance
              .collection('space_owner_notifications')
              .doc(notification.id)
              .update({'read': true});
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Payment icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _getBorderColor(notification).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _getPaymentIcon(notification),
                  color: _getBorderColor(notification),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              // Notification content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (notification.paymentMethod != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getBorderColor(notification),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              notification.paymentMethod!.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.message,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (notification.amount != null)
                          Text(
                            'LKR ${notification.amount!.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _getBorderColor(notification),
                            ),
                          ),
                        Text(
                          _formatTime(notification.createdAt),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}
