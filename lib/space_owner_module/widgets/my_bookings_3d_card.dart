import 'package:flutter/material.dart';

class MyBookings3DCard extends StatefulWidget {
  final int activeCount;
  final int acceptedCount;
  final int totalCount;

  const MyBookings3DCard({
    super.key,
    this.activeCount = 0,
    this.acceptedCount = 0,
    this.totalCount = 0,
  });

  @override
  State<MyBookings3DCard> createState() => _MyBookings3DCardState();
}

class _MyBookings3DCardState extends State<MyBookings3DCard> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0xFF1B233D),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top gradient section with logo
          Container(
            height: 120,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF11998E),
                  Color(0xFF38EF7D),
                ],
              ),
            ),
            child: Stack(
              children: [
                // Diagonal border decoration
                Positioned(
                  left: 0,
                  top: 0,
                  child: ClipPath(
                    clipper: DiagonalClipper(),
                    child: Container(
                      height: 35,
                      width: 100,
                      decoration: const BoxDecoration(
                        color: Color(0xFF1B233D),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1B233D),
                              spreadRadius: 10,
                              offset: const Offset(-10, -10),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Corner blend effect
                Positioned(
                  left: 0,
                  top: 35,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(15),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1B233D),
                          spreadRadius: 5,
                          offset: const Offset(-5, -5),
                        ),
                      ],
                    ),
                  ),
                ),
                // Top right corner decoration
                Positioned(
                  right: -15,
                  top: 0,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(10),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1B233D),
                          spreadRadius: 2,
                          offset: const Offset(-5, -5),
                        ),
                      ],
                    ),
                  ),
                ),
                // Icon in center
                const Center(
                  child: Icon(
                    Icons.event_note_rounded,
                    size: 55,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          // Bottom stats section
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Text(
                  'MY BOOKINGS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatItem('${widget.activeCount}', 'Active'),
                    Container(
                      height: 35,
                      width: 1,
                      color: Colors.white.withOpacity(0.2),
                    ),
                    _buildStatItem('${widget.acceptedCount}', 'Booking'),
                    Container(
                      height: 35,
                      width: 1,
                      color: Colors.white.withOpacity(0.2),
                    ),
                    _buildStatItem('${widget.totalCount}', 'Total'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFFAADEF3),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class DiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.lineTo(0, size.height);
    path.lineTo(size.width - 15, size.height);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
