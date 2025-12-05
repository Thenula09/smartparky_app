import 'package:flutter/material.dart';

enum NotificationCardType {
  newBooking,
  payment,
  spaceAvailable,
}

class LiquidNotificationCard extends StatefulWidget {
  final String title;
  final String message;
  final NotificationCardType type;

  const LiquidNotificationCard({
    super.key,
    required this.title,
    required this.message,
    required this.type,
  });

  @override
  State<LiquidNotificationCard> createState() => _LiquidNotificationCardState();
}

class _LiquidNotificationCardState extends State<LiquidNotificationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  bool _isHovered = false;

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

  Color _getGradientStartColor() {
    switch (widget.type) {
      case NotificationCardType.newBooking:
        return const Color(0xFF34C759); // Green
      case NotificationCardType.payment:
        return const Color(0xFF000000); // Black
      case NotificationCardType.spaceAvailable:
        return const Color(0xFFFF9500); // Orange
    }
  }

  Color _getGradientEndColor() {
    switch (widget.type) {
      case NotificationCardType.newBooking:
        return const Color(0xFF30D158);
      case NotificationCardType.payment:
        return const Color(0xFF0A84FF); // Blue
      case NotificationCardType.spaceAvailable:
        return const Color(0xFFFFB340);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) {
        setState(() => _isHovered = true);
        _glowController.forward();
      },
      onExit: (_) {
        setState(() => _isHovered = false);
        _glowController.reverse();
      },
      child: AnimatedBuilder(
        animation: _glowController,
        builder: (context, child) {
          return Container(
            width: double.infinity,
            height: 110,
            decoration: BoxDecoration(
              color: const Color(0xFF29292C),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              children: [
                // Border glow effect
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  left: _isHovered ? -100 : -200,
                  top: _isHovered ? -100 : -200,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: _glowController.value * 0.1,
                    child: Container(
                      width: 320,
                      height: 320,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white,
                            Colors.white.withOpacity(0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Inner container with border
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(1),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF18181B),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Stack(
                        children: [
                          // Inner glow effect
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 300),
                            left: _isHovered ? -100 : -200,
                            top: _isHovered ? -100 : -200,
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 300),
                              opacity: _glowController.value * 0.1,
                              child: Container(
                                width: 320,
                                height: 320,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      Colors.white,
                                      Colors.white.withOpacity(0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Gradient accent bar
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 300),
                            left: 8,
                            top: 10,
                            bottom: 10,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 4,
                              transform: Matrix4.translationValues(
                                _isHovered ? 2.4 : 0,
                                0,
                                0,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    _getGradientStartColor(),
                                    _getGradientEndColor(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Content
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  transform: Matrix4.translationValues(
                                    _isHovered ? 2.4 : 0,
                                    0,
                                    0,
                                  ),
                                  child: Text(
                                    widget.title,
                                    style: TextStyle(
                                      color: _getGradientStartColor(),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  transform: Matrix4.translationValues(
                                    _isHovered ? 4 : 0,
                                    0,
                                    0,
                                  ),
                                  child: Text(
                                    widget.message,
                                    style: const TextStyle(
                                      color: Color(0xFF99999D),
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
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
