import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/booking.dart';
import '../services/driver_booking_service.dart';
import '../widgets/parking_request_card.dart'; // Assuming this can be adapted or a new card is made
import 'dashboard_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  final int initialTabIndex;

  const MyBookingsScreen({Key? key, this.initialTabIndex = 0}) : super(key: key);

  @override
  _MyBookingsScreenState createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
        backgroundColor: const Color(0xFF008000),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const DriverDashboardScreen()),
              (route) => false,
            );
          },
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBookingsList(status: ['reserved', 'active']),
          _buildBookingsList(status: ['completed', 'cancelled']),
        ],
      ),
    );
  }

  Widget _buildBookingsList({required List<String> status}) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: context.read<DriverBookingService>().getUserBookings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No bookings found.'));
        }

        final allBookings = snapshot.data!;
        final filteredBookings = allBookings.where((booking) => status.contains(booking['status'])).toList();

        if (filteredBookings.isEmpty) {
          return Center(child: Text('No bookings in this category.'));
        }

        return ListView.builder(
          itemCount: filteredBookings.length,
          itemBuilder: (context, index) {
            final bookingData = filteredBookings[index];
            // This is a hack. ParkingRequestCard expects DriverParking.
            // I will need to adjust this. For now, I'm creating a dummy object.
            // A better solution would be to create a unified booking model or adapt the card.
            final booking = Booking.fromMap(bookingData);
            return ListTile(
              title: Text(booking.spotName),
              subtitle: Text('Status: ${booking.status}'),
              trailing: Text('LKR ${booking.pricePerHour}'),
            );
          },
        );
      },
    );
  }
}
