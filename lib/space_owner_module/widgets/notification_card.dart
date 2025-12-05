import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:convert';
import '../models/notification_item.dart';
import '../screens/my_bookings_screen.dart';

class NotificationCard extends StatefulWidget {
  final NotificationItem notification;
  final VoidCallback onTap;
  final VoidCallback? onAccept;
  final VoidCallback? onCancel;

  const NotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
    this.onAccept,
    this.onCancel,
  });

  @override
  State<NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<NotificationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  void _showQRCodeDialog(BuildContext context) {
    if (widget.notification.notificationId == null) {
      // No bookingId available, show a snackbar or handle accordingly
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No QR code available for this notification')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Booking QR Code'),
          content: SizedBox(
            width: 200,
            height: 200,
            child: QrImageView(
              data: widget.notification.notificationId!,
              version: QrVersions.auto,
              size: 200.0,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  IconData _getIcon(NotificationType type) {
    switch (type) {
      case NotificationType.newBooking:
        return Icons.event_available;
      case NotificationType.paymentReceived:
        return Icons.payment;
      case NotificationType.spaceAvailable:
        return Icons.local_parking;
      case NotificationType.general:
        return Icons.notifications;
    }
    throw Exception('Unknown NotificationType: $type');
  }

  Color _getColor(NotificationType type) {
    switch (type) {
      case NotificationType.newBooking:
        return const Color(0xFF34C759);
      case NotificationType.paymentReceived:
        return const Color(0xFF000000); // Black
      case NotificationType.spaceAvailable:
        return const Color(0xFFFF9500);
      case NotificationType.general:
        return Colors.grey;
    }
    throw Exception('Unknown NotificationType: $type');
  }

  String _getTimeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return DateFormat('MMM d, h:mm a').format(time);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = _getColor(widget.notification.type);

    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        _glowController.forward();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        _glowController.reverse();
        widget.onTap();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
        _glowController.reverse();
      },
      child: AnimatedBuilder(
        animation: _glowController,
        builder: (context, child) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF18181B),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: cardColor.withOpacity(0.3 * _glowController.value),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  left: 8,
                  top: 10,
                  bottom: 10,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 4,
                    transform: Matrix4.translationValues(
                      _isPressed ? 2 : 0,
                      0,
                      0,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          cardColor,
                          cardColor.withOpacity(0.7),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        transform: Matrix4.translationValues(
                          _isPressed ? 2 : 0,
                          0,
                          0,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cardColor.withOpacity(0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: cardColor.withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            _getIcon(widget.notification.type),
                            color: cardColor,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              transform: Matrix4.translationValues(
                                _isPressed ? 3 : 0,
                                0,
                                0,
                              ),
                              child: Text(
                                widget.notification.title,
                                style: TextStyle(
                                  color: cardColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (widget.notification.type ==
                                    NotificationType.newBooking &&
                                widget.notification.customerName != null)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                transform: Matrix4.translationValues(
                                  _isPressed ? 4 : 0,
                                  0,
                                  0,
                                ),
                                padding:
                                    const EdgeInsets.only(top: 4, bottom: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Customer: ${widget.notification.customerName}',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.95),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    if (widget.notification.vehicleNumber !=
                                        null)
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.directions_car,
                                            size: 14,
                                            color: Color(0xFF99999D),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '${widget.notification.vehicleNumber}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          if (widget.notification.vehicleType !=
                                              null) ...[
                                            const SizedBox(width: 8),
                                            Text(
                                              '(${widget.notification.vehicleType})',
                                              style: const TextStyle(
                                                color: Color(0xFF99999D),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    const SizedBox(height: 4),
                                    if (widget.notification.slotNumber != null)
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.local_parking,
                                            size: 14,
                                            color: Color(0xFF99999D),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Slot ${widget.notification.slotNumber}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    const SizedBox(height: 4),
                                    if (widget.notification.bookingTime != null)
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.access_time,
                                            size: 14,
                                            color: Color(0xFF99999D),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            DateFormat('MMM d, h:mm a').format(
                                                widget
                                                    .notification.bookingTime!),
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withOpacity(0.95),
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            if (widget.notification.type !=
                                NotificationType.newBooking)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                transform: Matrix4.translationValues(
                                    _isPressed ? 4 : 0, 0, 0),
                                child: Text(
                                  widget.notification.message,
                                  style: const TextStyle(
                                      color: Color(0xFF99999D), fontSize: 14),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              transform: Matrix4.translationValues(
                                _isPressed ? 4 : 0,
                                0,
                                0,
                              ),
                              child: Text(
                                _getTimeAgo(widget.notification.time),
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            if (widget.notification.type ==
                                    NotificationType.newBooking &&
                                widget.onAccept != null &&
                                widget.onCancel != null)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                transform: Matrix4.translationValues(
                                  _isPressed ? 4 : 0,
                                  0,
                                  0,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                      top: 8.0, right: 4.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton(
                                        onPressed: widget.onCancel,
                                        style: TextButton.styleFrom(
                                          backgroundColor:
                                              Colors.red.withOpacity(0.2),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 8),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                        ),
                                        child: const Text(
                                          'Cancel',
                                          style: TextStyle(
                                              color: Colors.red, fontSize: 14),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      TextButton.icon(
                                        onPressed: () {
                                          _showQRCodeDialog(context);
                                        },
                                        style: TextButton.styleFrom(
                                          backgroundColor:
                                              Colors.blue.withOpacity(0.2),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                        ),
                                        icon: const Icon(
                                          Icons.qr_code,
                                          color: Colors.blue,
                                          size: 18,
                                        ),
                                        label: const Text(
                                          'QR',
                                          style: TextStyle(
                                              color: Colors.blue, fontSize: 14),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      TextButton(
                                        onPressed: widget.onAccept,
                                        style: TextButton.styleFrom(
                                          backgroundColor:
                                              Colors.green.withOpacity(0.2),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 8),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                        ),
                                        child: const Text(
                                          'OK',
                                          style: TextStyle(
                                              color: Colors.green,
                                              fontSize: 14),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (!widget.notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: cardColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
