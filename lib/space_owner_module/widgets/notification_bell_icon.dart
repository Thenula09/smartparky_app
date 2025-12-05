import 'package:flutter/material.dart';
import 'dart:math' as math;

enum NotificationType {
  spaceAvailable,
  paymentReceived,
  newBooking,
  none,
}

class NotificationBellIcon extends StatefulWidget {
  final NotificationType type;
  final int count;
  final VoidCallback onTap;

  const NotificationBellIcon({
    super.key,
    this.type = NotificationType.none,
    this.count = 0,
    required this.onTap,
  });

  @override
  State<NotificationBellIcon> createState() => _NotificationBellIconState();
}

class _NotificationBellIconState extends State<NotificationBellIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getIconColor() {
    switch (widget.type) {
      case NotificationType.spaceAvailable:
        return Colors.orange;
      case NotificationType.paymentReceived:
        return Colors.black; // Black for payment notifications
      case NotificationType.newBooking:
        return Colors.green;
      case NotificationType.none:
        return Colors.grey.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Glow effect when there are notifications
              if (widget.count > 0)
                Transform.scale(
                  scale: 1 + (math.sin(_controller.value * 2 * math.pi) * 0.2),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _getIconColor().withOpacity(0.4),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                  ),
                ),
              // Bell icon with rotation and shake
              Transform.rotate(
                angle: widget.count > 0
                    ? math.sin(_controller.value * 4 * math.pi) * 0.2
                    : 0,
                child: Transform.translate(
                  offset: widget.count > 0
                      ? Offset(
                          math.sin(_controller.value * 8 * math.pi) * 2,
                          0,
                        )
                      : Offset.zero,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: widget.count > 0
                          ? RadialGradient(
                              colors: [
                                Colors.white,
                                _getIconColor().withOpacity(0.1),
                              ],
                            )
                          : null,
                      color: widget.count == 0 ? Colors.white : null,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _getIconColor().withOpacity(0.3),
                          blurRadius: widget.count > 0 ? 15 : 8,
                          spreadRadius: widget.count > 0 ? 3 : 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      widget.count > 0
                          ? Icons.notifications_active
                          : Icons.notifications_outlined,
                      color: _getIconColor(),
                      size: 24,
                    ),
                  ),
                ),
              ),
              // Animated badge with pulse effect
              if (widget.count > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Pulse ring
                      Transform.scale(
                        scale: 1 +
                            (math.sin(_controller.value * 2 * math.pi) * 0.3),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.red.withOpacity(0.5),
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                      // Main badge
                      Transform.scale(
                        scale: 1 +
                            (math.sin(_controller.value * 2 * math.pi) * 0.15),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Colors.red,
                                Color(0xFFFF6B6B),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.withOpacity(0.5),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 20,
                            minHeight: 20,
                          ),
                          child: Center(
                            child: Text(
                              widget.count > 9 ? '9+' : widget.count.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
