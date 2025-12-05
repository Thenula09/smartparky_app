import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/booking_service.dart';

class BookingItem {
  final String id;
  final String customerName;
  final String customerPhone;
  final String spaceId;
  final DateTime bookingTime;
  final int duration; // in hours
  final double amount;
  final BookingStatus status;
  final String? vehicleNumber;
  final String? vehicleType;
  final DateTime? acceptedAt;
  final DateTime? createdAt;

  BookingItem({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.spaceId,
    required this.bookingTime,
    required this.duration,
    required this.amount,
    required this.status,
    this.vehicleNumber,
    this.vehicleType,
    this.acceptedAt,
    this.createdAt,
  });
}

enum BookingStatus {
  now, // Currently active
  booking, // Booked
  cancelled, // Cancelled
}

class MyBookingsScreen extends StatefulWidget {
  final String? highlightedBookingId;
  final bool autoOpenBooking;
  final int? initialTabIndex;
  final bool showCompleteExtendButtons;

  const MyBookingsScreen({
    super.key,
    this.highlightedBookingId,
    this.autoOpenBooking = false,
    this.initialTabIndex,
    this.showCompleteExtendButtons = false,
  });

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  // Minimal implementation for extend time
  Future<void> _extendTime(BookingItem booking) async {
    // TODO: Implement extend time logic (show dialog, update Firestore, etc.)
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Extend Time feature coming soon!'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Now'),
            Tab(text: 'Booking'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTabContent(BookingStatus.now),
          _buildTabContent(BookingStatus.booking),
          _buildTabContent(BookingStatus.cancelled),
        ],
      ),
    );
  }

  late TabController _tabController;
  final BookingService _bookingService = BookingService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex ?? 0,
    );

    // Add listener for tab changes
    _tabController.addListener(() {
      if (mounted && !_tabController.indexIsChanging) {
        print('🔄 [TAB CHANGE] Switched to tab index: ${_tabController.index}');
        setState(() {
          // Trigger rebuild when tab changes
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Auto-navigate to correct tab if highlightedBookingId is provided
    if (widget.highlightedBookingId != null && widget.autoOpenBooking) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateToBooking(widget.highlightedBookingId!);
      });
    }
  }

  Future<void> _navigateToBooking(String bookingId) async {
    print('🎯 [AUTO NAV] Looking for booking: $bookingId');

    try {
      final bookingDoc = await FirebaseFirestore.instance
          .collection('driver_bookings')
          .doc(bookingId)
          .get();

      if (!bookingDoc.exists) {
        print('❌ [AUTO NAV] Booking not found: $bookingId');
        return;
      }

      final data = bookingDoc.data()!;
      final status = data['status'] as String?;
      final mappedStatus = _mapStatus(status ?? 'booking');

      // Navigate to correct tab
      int targetTab = 1; // Default to Booking tab
      switch (mappedStatus) {
        case BookingStatus.now:
          targetTab = 0; // Now tab
          break;
        case BookingStatus.booking:
          targetTab = 1; // Booking tab
          break;
        case BookingStatus.cancelled:
          targetTab = 2; // Cancelled tab
          break;
      }

      print(
          '✅ [AUTO NAV] Navigating to tab $targetTab for status: ${mappedStatus.name}');

      if (mounted) {
        _tabController.animateTo(targetTab);
      }
    } catch (e) {
      print('❌ [AUTO NAV] Error: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _getStatusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.now:
        return Colors.green;
      case BookingStatus.booking:
        return Colors.blue;
      case BookingStatus.cancelled:
        return Colors.red;
    }
  }

  Widget _buildActiveBookingCardWithTimer(BookingItem booking,
      {bool isHighlighted = false}) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('space_owner_bookings')
          .doc(booking.id)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data?.data() as Map<String, dynamic>?;
        if (data == null) {
          return const SizedBox();
        }

        final startTime =
            (data['startTime'] as Timestamp?)?.toDate() ?? DateTime.now();
        final hourlyRate = (data['hourlyRate'] as num?)?.toDouble() ?? 0.0;

        return TweenAnimationBuilder(
          duration: const Duration(milliseconds: 500),
          tween: Tween<double>(begin: 0.0, end: 1.0),
          builder: (context, double value, child) {
            return Transform.scale(
              scale: 0.9 + (value * 0.1),
              child: Opacity(
                opacity: value,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isHighlighted
                          ? [
                              Colors.amber.shade100,
                              Colors.amber.shade200,
                            ]
                          : [
                              Colors.green.shade50,
                              Colors.green.shade100,
                            ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: isHighlighted
                            ? Colors.amber.withOpacity(0.5)
                            : Colors.green.withOpacity(0.3),
                        blurRadius: isHighlighted ? 30 : 20,
                        offset: const Offset(0, 8),
                        spreadRadius: isHighlighted ? 5 : 2,
                      ),
                    ],
                    border: Border.all(
                      color:
                          isHighlighted ? Colors.amber.shade700 : Colors.green,
                      width: isHighlighted ? 3 : 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Active Status Badge with Pulse Animation
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.green.withOpacity(0.5),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TweenAnimationBuilder(
                                    duration:
                                        const Duration(milliseconds: 1000),
                                    tween: Tween<double>(begin: 0.5, end: 1.0),
                                    builder:
                                        (context, double pulseValue, child) {
                                      return Opacity(
                                        opacity: pulseValue,
                                        child: Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      );
                                    },
                                    onEnd: () =>
                                        setState(() {}), // Loop animation
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'ACTIVE NOW',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              booking.spaceId,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Timer Display - Updates every minute
                        StreamBuilder(
                          stream: Stream.periodic(const Duration(
                              seconds:
                                  1)), // Update every second for smooth display
                          builder: (context, snapshot) {
                            final now = DateTime.now();
                            final elapsed = now.difference(startTime);
                            final elapsedSeconds = elapsed.inSeconds;
                            final hours = elapsed.inHours;
                            final minutes = (elapsed.inMinutes % 60);
                            final seconds = (elapsedSeconds % 60);

                            // Calculate current amount based on elapsed time
                            final calculatedAmount =
                                (elapsed.inMinutes / 60) * hourlyRate;

                            // Update Firestore with new amount every minute
                            if (snapshot.hasData &&
                                elapsed.inMinutes > 0 &&
                                (elapsed.inSeconds % 60 == 0)) {
                              // Only update every 60 seconds
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                FirebaseFirestore.instance
                                    .collection('space_owner_bookings')
                                    .doc(booking.id)
                                    .update({
                                  'currentAmount': calculatedAmount,
                                  'lastUpdated': Timestamp.now(),
                                  'elapsedMinutes': elapsed.inMinutes,
                                }).catchError((e) {
                                  print('⚠️ Error updating amount: $e');
                                });
                              });
                            }

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.green.shade300,
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      // Elapsed Time
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.timer,
                                                color: Colors.green,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Elapsed Time',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                                            style: const TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green,
                                            ),
                                          ),
                                        ],
                                      ),

                                      // Current Amount
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.attach_money,
                                                color: Colors.green,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Current Amount',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Rs. ${calculatedAmount.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Divider(
                                      height: 1, color: Colors.grey.shade300),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Rate: Rs. ${hourlyRate.toStringAsFixed(2)}/hr',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey.shade700,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'Started: ${DateFormat('HH:mm').format(startTime)}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey.shade700,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 16),

                        // Customer Info
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.deepPurple.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.person,
                                  color: Colors.deepPurple,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      booking.customerName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Icon(Icons.phone,
                                            size: 11,
                                            color: Colors.grey.shade600),
                                        const SizedBox(width: 4),
                                        Text(
                                          booking.customerPhone,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  // Call action
                                },
                                icon: const Icon(Icons.phone),
                                color: Colors.green,
                                iconSize: 20,
                              ),
                            ],
                          ),
                        ),

                        // Vehicle Info
                        if (booking.vehicleNumber != null ||
                            booking.vehicleType != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.directions_car,
                                  color: Colors.blue,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                if (booking.vehicleNumber != null)
                                  Text(
                                    booking.vehicleNumber!,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                if (booking.vehicleType != null) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      booking.vehicleType!.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],

                        // Action Buttons - Show only if highlighted and showCompleteExtendButtons is true
                        if (isHighlighted &&
                            widget.showCompleteExtendButtons) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _completeBooking(booking),
                                  icon: const Icon(Icons.done_all, size: 20),
                                  label: const Text('Complete'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF11998E),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _extendTime(booking),
                                  icon: const Icon(Icons.access_time, size: 20),
                                  label: const Text('Extend Time'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF11998E),
                                    side: const BorderSide(
                                        color: Color(0xFF11998E), width: 2),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // Removed Action Buttons - Cancel/Complete only shown in QR scanner on 2nd scan
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _getStatusText(BookingStatus status) {
    switch (status) {
      case BookingStatus.now:
        return 'Active Now';
      case BookingStatus.booking:
        return 'Booked';
      case BookingStatus.cancelled:
        return 'Cancelled';
    }
  }

  Widget _buildBookingCard(BookingItem booking, {bool isHighlighted = false}) {
    // For active bookings in "Now" tab, show timer card
    if (booking.status == BookingStatus.now) {
      return _buildActiveBookingCardWithTimer(booking,
          isHighlighted: isHighlighted);
    }

    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 500),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (context, double value, child) {
        return Transform.scale(
          scale: 0.9 + (value * 0.1),
          child: Opacity(
            opacity: value,
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isHighlighted
                      ? [
                          Colors.amber.shade50,
                          Colors.amber.shade100,
                        ]
                      : [
                          Colors.white,
                          _getStatusColor(booking.status).withOpacity(0.02),
                        ],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: isHighlighted
                        ? Colors.amber.withOpacity(0.5)
                        : _getStatusColor(booking.status).withOpacity(0.15),
                    blurRadius: isHighlighted ? 30 : 20,
                    offset: const Offset(0, 8),
                    spreadRadius: isHighlighted ? 5 : 2,
                  ),
                  if (!isHighlighted)
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                ],
                border: Border.all(
                  color: isHighlighted
                      ? Colors.amber.shade700
                      : _getStatusColor(booking.status).withOpacity(0.3),
                  width: isHighlighted ? 3 : 2,
                ),
              ),
              child: Stack(
                children: [
                  // Animated gradient overlay
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(-1.0 + (value * 2), -1.0),
                          end: Alignment(1.0, 1.0),
                          colors: [
                            _getStatusColor(booking.status).withOpacity(0.05),
                            Colors.transparent,
                            _getStatusColor(booking.status).withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  // Main content
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status Badge
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _getStatusColor(booking.status)
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(booking.status),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _getStatusText(booking.status),
                                    style: TextStyle(
                                      color: _getStatusColor(booking.status),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              booking.spaceId,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Customer Info
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.deepPurple.withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.deepPurple,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    booking.customerName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(Icons.phone,
                                          size: 12,
                                          color: Colors.grey.shade600),
                                      const SizedBox(width: 4),
                                      Text(
                                        booking.customerPhone,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Call Button
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: IconButton(
                                onPressed: () {
                                  // Handle call action
                                },
                                icon: const Icon(Icons.phone),
                                color: Colors.green,
                                iconSize: 20,
                              ),
                            ),
                          ],
                        ),

                        // Vehicle Info (if available)
                        if (booking.vehicleNumber != null ||
                            booking.vehicleType != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.blue.withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.directions_car,
                                  color: Colors.blue,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                if (booking.vehicleNumber != null) ...[
                                  Text(
                                    booking.vehicleNumber!,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  if (booking.vehicleType != null) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        booking.vehicleType!.toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue.shade700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ] else if (booking.vehicleType != null)
                                  Text(
                                    booking.vehicleType!,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),

                        // Booking Details
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.grey.shade50,
                                Colors.grey.shade100,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              // Date & Time Row
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.calendar_today,
                                      size: 18,
                                      color: Colors.blue,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Booking Date',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          DateFormat('MMM dd, yyyy')
                                              .format(booking.bookingTime),
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.access_time,
                                          size: 16,
                                          color: Colors.blue,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          DateFormat('HH:mm:ss')
                                              .format(booking.bookingTime),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),
                              Divider(height: 1, color: Colors.grey.shade300),
                              const SizedBox(height: 12),

                              // Duration & Amount Row
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _buildDetailItem(
                                    Icons.timer,
                                    'Duration',
                                    '${booking.duration.toString().padLeft(2, '0')}:00',
                                  ),
                                  Container(
                                    width: 1,
                                    height: 40,
                                    color: Colors.grey.shade300,
                                  ),
                                  _buildDetailItem(
                                    Icons.attach_money,
                                    'Amount',
                                    'Rs. ${booking.amount.toStringAsFixed(2)}',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Active/Back Buttons (only show if payment status is "done" and status is "booking")
                        if (booking.status == BookingStatus.booking)
                          FutureBuilder<DocumentSnapshot>(
                            future: FirebaseFirestore.instance
                                .collection('driver_bookings')
                                .doc(booking.id)
                                .get(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) return const SizedBox();

                              final data = snapshot.data?.data()
                                  as Map<String, dynamic>?;
                              final paymentStatus =
                                  data?['paymentStatus'] as String?;

                              if (paymentStatus != 'done')
                                return const SizedBox();

                              return Column(
                                children: [
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          const Color(0xFF11998E)
                                              .withOpacity(0.1),
                                          const Color(0xFF38EF7D)
                                              .withOpacity(0.1),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFF11998E)
                                            .withOpacity(0.3),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.check_circle,
                                              color: Color(0xFF11998E),
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            const Expanded(
                                              child: Text(
                                                'Payment Verified - Ready to Activate',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF11998E),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: ElevatedButton.icon(
                                                onPressed: () =>
                                                    _activateBooking(booking),
                                                icon: const Icon(
                                                    Icons.play_arrow,
                                                    size: 20),
                                                label: const Text('Active'),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      const Color(0xFF11998E),
                                                  foregroundColor: Colors.white,
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 12),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () =>
                                                    _rejectBooking(booking),
                                                icon: const Icon(Icons.cancel,
                                                    size: 20),
                                                label: const Text('Back'),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: Colors.red,
                                                  side: const BorderSide(
                                                      color: Colors.red),
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 12),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 18, color: Colors.deepPurple),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildTabContent(BookingStatus status) {
    // Create a fresh stream for each tab to avoid subscription issues
    final tabStream = _bookingService.getOwnerBookings();

    return StreamBuilder<QuerySnapshot>(
      key: ValueKey('booking_tab_${status.name}'),
      stream: tabStream,
      builder: (context, snapshot) {
        print(
            '📖 [MY BOOKINGS - ${status.name}] StreamBuilder triggered, connectionState: ${snapshot.connectionState}, hasData: ${snapshot.hasData}');
        if (snapshot.hasError) {
          print('❌ [MY BOOKINGS - ${status.name}] Error: ${snapshot.error}');
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        // Show loading only on initial waiting, not when stream is active
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          print(
              '⏳ [MY BOOKINGS - ${status.name}] Initial loading (waiting + no data)...');
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData) {
          print(
              '⚠️ [MY BOOKINGS - ${status.name}] hasData is false, connectionState: ${snapshot.connectionState}');
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.data == null) {
          print('⚠️ [MY BOOKINGS - ${status.name}] data is null');
          return const Center(child: CircularProgressIndicator());
        }

        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser == null) {
          return const Center(child: Text('Not authenticated'));
        }

        print('📖 [MY BOOKINGS] Loading bookings for tab: ${status.name}');
        print('👤 [MY BOOKINGS] User ID: ${currentUser.uid}');

        final docs = snapshot.data!.docs;
        print(
            '📊 [MY BOOKINGS - ${status.name}] Total documents from query: ${docs.length}');

        final bookings = docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final slotId = data['slotId'] as String?;
          final spaceowner = slotId?.split('_').first;
          final docStatus = data['status'] as String?;
          print(
              '🔍 [MY BOOKINGS] Doc ${doc.id}: slotId=$slotId, spaceowner=$spaceowner, status=$docStatus');

          // Filter by current user's spaces
          final currentUserId = _bookingService.currentUserId;
          final matches = spaceowner == currentUserId;
          if (matches) {
            print(
                '✅ [MY BOOKINGS] Document ${doc.id} matches this owner (status: $docStatus)');
          }
          return matches;
        }).map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final mappedStatus = _mapStatus(data['status'] ?? 'booking');
          print(
              '🔄 [MY BOOKINGS] Mapping doc ${doc.id}: status="${data['status']}" -> ${mappedStatus.name}');

          // Get bookingTime from multiple possible fields
          DateTime bookingTime = DateTime.now();
          try {
            if (data['bookingTime'] != null &&
                data['bookingTime'] is Timestamp) {
              bookingTime = (data['bookingTime'] as Timestamp).toDate();
            } else if (data['createdAt'] != null &&
                data['createdAt'] is Timestamp) {
              bookingTime = (data['createdAt'] as Timestamp).toDate();
            } else if (data['acceptedAt'] != null &&
                data['acceptedAt'] is Timestamp) {
              bookingTime = (data['acceptedAt'] as Timestamp).toDate();
            }
          } catch (e) {
            print(
                '⚠️ [MY BOOKINGS] Error parsing timestamp for doc ${doc.id}: $e');
            bookingTime = DateTime.now();
          }

          // Get acceptedAt and createdAt timestamps
          DateTime? acceptedAt;
          DateTime? createdAt;
          try {
            if (data['acceptedAt'] != null && data['acceptedAt'] is Timestamp) {
              acceptedAt = (data['acceptedAt'] as Timestamp).toDate();
            }
            if (data['createdAt'] != null && data['createdAt'] is Timestamp) {
              createdAt = (data['createdAt'] as Timestamp).toDate();
            }
          } catch (e) {
            print('⚠️ [MY BOOKINGS] Error parsing additional timestamps: $e');
          }

          return BookingItem(
            id: doc.id,
            customerName:
                data['driverName'] ?? data['customerName'] ?? 'Unknown',
            customerPhone:
                data['driverPhone'] ?? data['customerPhone'] ?? 'N/A',
            spaceId: data['slotId']?.split('_').last ??
                data['slotNumber'] ??
                'Unknown',
            bookingTime: bookingTime,
            duration: data['duration'] ?? 1,
            amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
            status: mappedStatus,
            vehicleNumber: data['vehicleNumber'] as String?,
            vehicleType: data['vehicleType'] as String?,
            acceptedAt: acceptedAt,
            createdAt: createdAt,
          );
        }).where((booking) {
          final matches = booking.status == status;
          print(
              '🎯 [MY BOOKINGS] Booking ${booking.id} status=${booking.status.name}, looking for=${status.name}, matches=$matches');
          if (matches) {
            print(
                '✅ [MY BOOKINGS] *** MATCH FOUND *** Booking ${booking.id} will be displayed in ${status.name} tab');
          }
          return matches;
        }).toList();

        print(
            '✅ [MY BOOKINGS] Final bookings for ${status.name} tab: ${bookings.length}');

        if (bookings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 80,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No ${status == BookingStatus.booking ? 'booking' : status.name} bookings',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final booking = bookings[index];
            final isHighlighted = widget.highlightedBookingId != null &&
                booking.id == widget.highlightedBookingId;
            return _buildBookingCard(booking, isHighlighted: isHighlighted);
          },
        );
      },
    );
  }

  BookingStatus _mapStatus(String status) {
    switch (status) {
      case 'accepted':
        return BookingStatus.booking; // Accepted bookings show in "Booking" tab
      case 'cancelled':
      case 'rejected':
        return BookingStatus.cancelled;
      case 'active':
        return BookingStatus.now;
      default:
        return BookingStatus.booking;
    }
  }

  Future<void> _activateBooking(BookingItem booking) async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Get space owner pricing data
      final ownerDoc = await FirebaseFirestore.instance
          .collection('space_owners')
          .doc(userId)
          .get();

      final ownerData = ownerDoc.data();
      if (ownerData == null) {
        throw Exception('Space owner data not found');
      }

      final hourlyPricing = ownerData['hourlyPricing'] as Map<String, dynamic>?;
      if (hourlyPricing == null) {
        throw Exception(
            'Pricing not configured. Please set district pricing first.');
      }

      // Get booking data
      final bookingDoc = await FirebaseFirestore.instance
          .collection('driver_bookings')
          .doc(booking.id)
          .get();

      final bookingData = bookingDoc.data();
      if (bookingData == null) {
        throw Exception('Booking not found');
      }

      final vehicleType = bookingData['vehicleType'] as String? ?? 'car';
      final hourlyRate =
          (hourlyPricing[vehicleType] as num?)?.toDouble() ?? 0.0;

      if (hourlyRate <= 0) {
        throw Exception('Invalid hourly rate for vehicle type: $vehicleType');
      }

      final now = DateTime.now();

      // 1. Update driver_bookings
      await FirebaseFirestore.instance
          .collection('driver_bookings')
          .doc(booking.id)
          .update({
        'status': 'active',
        'activatedAt': Timestamp.fromDate(now),
      });

      // 2. Create space_owner_bookings document
      await FirebaseFirestore.instance
          .collection('space_owner_bookings')
          .doc(booking.id)
          .set({
        'bookingId': booking.id,
        'driverId': bookingData['driverId'],
        'spaceOwnerId': userId,
        'slotId': bookingData['slotId'],
        'vehicleType': vehicleType,
        'vehicleNumber': bookingData['vehicleNumber'],
        'startTime': Timestamp.fromDate(now),
        'hourlyRate': hourlyRate,
        'currentAmount': 0.0, // Will be updated by timer
        'status': 'active',
        'createdAt': Timestamp.fromDate(now),
      });

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Booking activated! Timer started - Rs. ${hourlyRate.toStringAsFixed(2)}/hr',
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF11998E),
          duration: const Duration(seconds: 3),
        ),
      );

      print('✅ [ACTIVATION] Booking ${booking.id} activated successfully!');
      print('🔄 [ACTIVATION] Switching to Now tab...');

      // Wait a moment for Firestore to propagate, then switch to "Now" tab
      if (mounted) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          _tabController.animateTo(0); // 0 = Now tab
          print('✅ [ACTIVATION] Switched to Now tab');
          setState(() {});
        }
      }
    } catch (e) {
      // Close loading dialog if open
      if (mounted) Navigator.pop(context);

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text('Error: ${e.toString()}')),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _rejectBooking(BookingItem booking) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Booking?'),
        content: const Text(
          'This will revert the payment status and cancel the booking. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Yes, Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Revert payment status to hold_placed and update status to rejected
      await FirebaseFirestore.instance
          .collection('driver_bookings')
          .doc(booking.id)
          .update({
        'paymentStatus': 'hold_placed',
        'status': 'rejected',
        'rejectedAt': Timestamp.now(),
        'rejectedBy': FirebaseAuth.instance.currentUser?.uid,
      });

      if (mounted) Navigator.pop(context); // Close loading

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.cancel, color: Colors.white),
              SizedBox(width: 8),
              Text('Booking rejected'),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );

      // Refresh the list
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close loading

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Complete booking method - shows payment dialog
  Future<void> _completeBooking(BookingItem booking) async {
    print(
        '🔔 [COMPLETE BOOKING] Starting completion for booking: ${booking.id}');
    print('🔔 [COMPLETE BOOKING] Booking status: ${booking.status.name}');

    // Fetch data from space_owner_bookings
    double? currentAmount;
    double? hourlyRate;
    DateTime? startTime;

    try {
      print(
          '📥 [COMPLETE BOOKING] Fetching data from space_owner_bookings/${booking.id}');
      final doc = await FirebaseFirestore.instance
          .collection('space_owner_bookings')
          .doc(booking.id)
          .get();

      if (doc.exists) {
        final data = doc.data();
        print('📊 [COMPLETE BOOKING] Document data: $data');

        if (data != null) {
          // Get hourly rate
          if (data['hourlyRate'] != null) {
            hourlyRate = (data['hourlyRate'] as num).toDouble();
            print(
                '💵 [COMPLETE BOOKING] Hourly rate: LKR ${hourlyRate.toStringAsFixed(2)}/hr');
          }

          // Get start time
          if (data['startTime'] != null) {
            startTime = (data['startTime'] as Timestamp).toDate();
            print(
                '🕐 [COMPLETE BOOKING] Start time from Firestore: $startTime');
          }

          // Get current amount (may be 0 if not updated)
          if (data['currentAmount'] != null) {
            currentAmount = (data['currentAmount'] as num).toDouble();
            print(
                '📊 [COMPLETE BOOKING] Stored currentAmount: LKR ${currentAmount.toStringAsFixed(2)}');
          }
        }
      } else {
        print(
            '❌ [COMPLETE BOOKING] Document does not exist in space_owner_bookings');
      }
    } catch (e) {
      print('❌ [COMPLETE BOOKING] Error fetching data: $e');
    }

    // Calculate real-time amount based on elapsed time
    final now = DateTime.now();
    final actualStartTime =
        startTime ?? booking.acceptedAt ?? booking.bookingTime;
    final duration = now.difference(actualStartTime);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;

    print('⏱️ [COMPLETE BOOKING] Duration: ${hours}h ${minutes}m');
    print('⏱️ [COMPLETE BOOKING] Start time: $actualStartTime');
    print('⏱️ [COMPLETE BOOKING] Current time: $now');

    // Calculate the real-time amount
    double displayAmount;
    if (booking.status == BookingStatus.now &&
        hourlyRate != null &&
        hourlyRate > 0) {
      // Calculate based on elapsed time and hourly rate
      final elapsedMinutes = duration.inMinutes;
      displayAmount = (elapsedMinutes / 60) * hourlyRate;
      print(
          '💰 [COMPLETE BOOKING] CALCULATED amount: LKR ${displayAmount.toStringAsFixed(2)} (${elapsedMinutes} min × LKR ${hourlyRate.toStringAsFixed(2)}/hr)');
    } else if (currentAmount != null && currentAmount > 0) {
      displayAmount = currentAmount;
      print(
          '💰 [COMPLETE BOOKING] Using STORED amount: LKR ${displayAmount.toStringAsFixed(2)}');
    } else {
      displayAmount = booking.amount;
      print(
          '💰 [COMPLETE BOOKING] Using BOOKING amount: LKR ${displayAmount.toStringAsFixed(2)}');
    }
    print('⏱️ [COMPLETE BOOKING] Current time: $now');

    // Show compact payment summary with correct amount
    final paymentMethod = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.receipt_long, color: Color(0xFF11998E)),
            SizedBox(width: 10),
            const Text('Payment Summary', style: TextStyle(fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('⏱️ ', style: TextStyle(fontSize: 18)),
                Text(
                  hours > 0 ? '$hours h $minutes m' : '$minutes min',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('💰 ', style: TextStyle(fontSize: 18)),
                Expanded(
                  child: Text(
                    'LKR ${displayAmount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: Color(0xFF11998E),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange, width: 1),
              ),
              child: Text(
                'Amount to pay now: LKR ${displayAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Colors.deepOrange,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Driver: ${booking.customerName}'),
            Text('Phone: ${booking.customerPhone}'),
            if (booking.vehicleNumber != null)
              Text('Vehicle: ${booking.vehicleNumber}'),
            const SizedBox(height: 18),
            const Text('Select Payment Method:',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context, 'cash'),
                  icon: const Icon(Icons.money),
                  label: const Text('Cash'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF11998E),
                    side: const BorderSide(color: Color(0xFF11998E)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, 'card'),
                  icon: const Icon(Icons.credit_card),
                  label: const Text('Card'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF11998E),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (paymentMethod == null) return;

    // Process payment based on selected method
    try {
      if (paymentMethod == 'cash') {
        // Cash payment flow
        await _processCashPayment(booking, displayAmount, paymentMethod);
      } else if (paymentMethod == 'card') {
        // Card payment flow
        await _processCardPayment(booking, displayAmount, paymentMethod);
      }
    } catch (e) {
      print('⚠️ Error processing payment: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error processing payment: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _processCashPayment(
      BookingItem booking, double currentAmount, String paymentMethod) async {
    // Show confirmation dialog for cash payment
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Cash Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Booking ID: ${booking.id}'),
            Text('Amount: LKR ${currentAmount.toStringAsFixed(2)}'),
            const SizedBox(height: 12),
            const Text(
              'Please prepare the exact amount in cash.',
              style: TextStyle(color: Colors.red),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.green),
            child: const Text('Confirm Payment'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final now = DateTime.now();
      final userId = FirebaseAuth.instance.currentUser?.uid;

      // Update booking status to completed
      await FirebaseFirestore.instance
          .collection('driver_bookings')
          .doc(booking.id)
          .update({
        'status': 'completed',
        'completedAt': Timestamp.now(),
        'finalAmount': currentAmount,
        'paymentMethod': paymentMethod,
      });

      // Create payment record
      await FirebaseFirestore.instance.collection('space_owner_payments').add({
        'bookingId': booking.id,
        'spaceOwnerId': userId,
        'driverId': booking.id,
        'driverName': booking.customerName,
        'driverPhone': booking.customerPhone,
        'vehicleNumber': booking.vehicleNumber,
        'vehicleType': booking.vehicleType,
        'amount': currentAmount,
        'paymentMethod': paymentMethod,
        'spaceId': booking.spaceId,
        'paymentDate': Timestamp.fromDate(now),
        'createdAt': Timestamp.fromDate(now),
      });

      // Create notification for payment received
      await FirebaseFirestore.instance
          .collection('space_owner_notifications')
          .add({
        'spaceOwnerId': userId,
        'type': 'payment_received',
        'title': 'Cash Payment Received',
        'message':
            'Received LKR ${currentAmount.toStringAsFixed(2)} from ${booking.customerName}',
        'bookingId': booking.id,
        'amount': currentAmount,
        'paymentMethod': paymentMethod,
        'read': false,
        'createdAt': Timestamp.fromDate(now),
      });

      // Add amount to space owner's total sales
      if (userId != null) {
        final ownerRef =
            FirebaseFirestore.instance.collection('space_owners').doc(userId);
        ownerRef.update({
          'totalSales': FieldValue.increment(currentAmount),
        });
      }

      print(
          '✅ [PAYMENT] Cash payment saved: LKR ${currentAmount.toStringAsFixed(2)}');

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cash payment completed successfully!'),
          backgroundColor: Color(0xFF11998E),
        ),
      );

      // Refresh the bookings list
      if (mounted) setState(() {});
    } catch (e) {
      print('⚠️ Error completing booking: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error completing booking: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _processCardPayment(
      BookingItem booking, double currentAmount, String paymentMethod) async {
    // Show confirmation dialog for card payment
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Card Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Booking ID: ${booking.id}'),
            Text('Amount: LKR ${currentAmount.toStringAsFixed(2)}'),
            const SizedBox(height: 12),
            const Text(
              'Please proceed with card payment.',
              style: TextStyle(color: Colors.blue),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.blue),
            child: const Text('Confirm Payment'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final now = DateTime.now();
      final userId = FirebaseAuth.instance.currentUser?.uid;

      // Update booking status to completed
      await FirebaseFirestore.instance
          .collection('driver_bookings')
          .doc(booking.id)
          .update({
        'status': 'completed',
        'completedAt': Timestamp.now(),
        'finalAmount': currentAmount,
        'paymentMethod': paymentMethod,
      });

      // Create payment record
      await FirebaseFirestore.instance.collection('space_owner_payments').add({
        'bookingId': booking.id,
        'spaceOwnerId': userId,
        'driverId': booking.id,
        'driverName': booking.customerName,
        'driverPhone': booking.customerPhone,
        'vehicleNumber': booking.vehicleNumber,
        'vehicleType': booking.vehicleType,
        'amount': currentAmount,
        'paymentMethod': paymentMethod,
        'spaceId': booking.spaceId,
        'paymentDate': Timestamp.fromDate(now),
        'createdAt': Timestamp.fromDate(now),
      });

      // Create notification for payment received
      await FirebaseFirestore.instance
          .collection('space_owner_notifications')
          .add({
        'spaceOwnerId': userId,
        'type': 'payment_received',
        'title': 'Card Payment Received',
        'message':
            'Received LKR ${currentAmount.toStringAsFixed(2)} from ${booking.customerName}',
        'bookingId': booking.id,
        'amount': currentAmount,
        'paymentMethod': paymentMethod,
        'read': false,
        'createdAt': Timestamp.fromDate(now),
      });

      // Add amount to space owner's total sales
      if (userId != null) {
        final ownerRef =
            FirebaseFirestore.instance.collection('space_owners').doc(userId);
        ownerRef.update({
          'totalSales': FieldValue.increment(currentAmount),
        });
      }

      print(
          '✅ [PAYMENT] Card payment saved: LKR ${currentAmount.toStringAsFixed(2)}');

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Card payment completed successfully!'),
          backgroundColor: Color(0xFF11998E),
        ),
      );

      // Refresh the bookings list
      if (mounted) setState(() {});
    } catch (e) {
      print('⚠️ Error completing booking: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error completing booking: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
