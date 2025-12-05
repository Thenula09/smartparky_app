import 'package:flutter/material.dart';
import 'dart:math' as math;

class AnimatedNotificationIcon extends StatefulWidget {
  const AnimatedNotificationIcon({super.key});

  @override
  State<AnimatedNotificationIcon> createState() =>
      _AnimatedNotificationIconState();
}

class _AnimatedNotificationIconState extends State<AnimatedNotificationIcon>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 3500),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return IconButton(
          onPressed: () {
            // TODO: Handle notification tap
          },
          icon: Transform.scale(
            scale: 1 + (math.sin(_pulseController.value * 2 * math.pi) * 0.08),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                  BoxShadow(
                    color: const Color(0xFF34C759).withOpacity(0.4),
                    blurRadius: 15,
                    spreadRadius: -3,
                  ),
                ],
                gradient: const LinearGradient(
                  colors: [
                    Colors.black54,
                    Colors.black,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Icon(
                Icons.notifications_active,
                color: Color(0xFF34C759),
                size: 22,
              ),
            ),
          ),
        );
      },
    );
  }
}
