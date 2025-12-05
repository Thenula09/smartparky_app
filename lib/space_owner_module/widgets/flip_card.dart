import 'package:flutter/material.dart';
import 'dart:math' as math;

class FlipCard extends StatefulWidget {
  final String cardNumber;
  final String validThru;
  final String cardHolder;
  final String cvv;
  final String totalIncome;
  final VoidCallback? onTap;

  const FlipCard({
    super.key,
    required this.cardNumber,
    required this.validThru,
    required this.cardHolder,
    required this.cvv,
    required this.totalIncome,
    this.onTap,
  });

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _showFront = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flipCard() {
    if (_showFront) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    setState(() {
      _showFront = !_showFront;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        _flipCard();
        if (widget.onTap != null) {
          Future.delayed(const Duration(milliseconds: 400), () {
            widget.onTap!();
          });
        }
      },
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final angle = _animation.value * math.pi;
          final transform = Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(angle);

          return Transform(
            transform: transform,
            alignment: Alignment.center,
            child: angle >= math.pi / 2
                ? Transform(
                    transform: Matrix4.identity()..rotateY(math.pi),
                    alignment: Alignment.center,
                    child: _buildBack(),
                  )
                : _buildFront(),
          );
        },
      ),
    );
  }

  Widget _buildFront() {
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1a1a1a),
            Color(0xFF2d2d2d),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 30,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Mastercard Logo
          Positioned(
            top: 16,
            right: 16,
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFF5F00),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(-12, 0),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFEB001B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Chip
          Positioned(
            top: 50,
            left: 24,
            child: Container(
              width: 45,
              height: 35,
              decoration: BoxDecoration(
                color: const Color(0xFFD4AF37),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 35,
                    height: 2,
                    color: const Color(0xFFB8960F),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 35,
                    height: 2,
                    color: const Color(0xFFB8960F),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 35,
                    height: 2,
                    color: const Color(0xFFB8960F),
                  ),
                ],
              ),
            ),
          ),
          // Contactless Icon
          Positioned(
            top: 55,
            left: 80,
            child: Transform.rotate(
              angle: math.pi / 2,
              child: Icon(
                Icons.wifi,
                color: Colors.white.withOpacity(0.7),
                size: 24,
              ),
            ),
          ),
          // Card Number
          Positioned(
            bottom: 70,
            left: 24,
            child: Text(
              widget.cardNumber,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
              ),
            ),
          ),
          // Total Income Label
          Positioned(
            bottom: 45,
            left: 24,
            child: Text(
              'TOTAL INCOME',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 9,
                letterSpacing: 1,
              ),
            ),
          ),
          // Total Income Amount
          Positioned(
            bottom: 20,
            left: 24,
            child: Text(
              widget.totalIncome,
              style: const TextStyle(
                color: Color(0xFF38EF7D),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // Valid Thru
          Positioned(
            bottom: 45,
            right: 100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VALID THRU',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 8,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  widget.validThru,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          // Card Holder
          Positioned(
            bottom: 20,
            right: 24,
            child: Text(
              widget.cardHolder,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBack() {
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1a1a1a),
            Color(0xFF2d2d2d),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Black Strip
          Positioned(
            top: 30,
            left: 0,
            right: 0,
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.8),
                    Colors.black,
                    Colors.black.withOpacity(0.8),
                  ],
                ),
              ),
            ),
          ),
          // White Strip for Signature
          Positioned(
            top: 90,
            left: 16,
            child: Container(
              width: 150,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          // CVV Strip
          Positioned(
            top: 90,
            right: 16,
            child: Container(
              width: 70,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
              alignment: Alignment.center,
              child: Text(
                widget.cvv,
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
