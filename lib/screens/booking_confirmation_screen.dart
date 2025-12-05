import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/parking_spot.dart';
import '../services/driver_booking_service.dart';
import 'booking_tracking_screen.dart';
import 'qr_scanner_screen.dart';

class BookingConfirmationScreen extends StatefulWidget {
  final String bookingId;
  final ParkingSpot parkingSpot;
  final String vehicleNumber;
  final String vehicleType;
  final double holdAmount;

  const BookingConfirmationScreen({
    Key? key,
    required this.bookingId,
    required this.parkingSpot,
    required this.vehicleNumber,
    required this.vehicleType,
    required this.holdAmount,
  }) : super(key: key);

  @override
  State<BookingConfirmationScreen> createState() => _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  String? _qrCodeData;

  @override
  void initState() {
    super.initState();
    _loadBookingDetails();
  }

  Future<void> _loadBookingDetails() async {
    try {
      final bookingService = Provider.of<DriverBookingService>(context, listen: false);
      final booking = await bookingService.getBookingById(widget.bookingId);
      
      if (booking != null && booking['qrCode'] != null) {
        setState(() {
          _qrCodeData = booking['qrCode'];
        });
      }
    } catch (e) {
      print('Error loading booking details: $e');
    }
  }

  void _startNavigation() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => BookingTrackingScreen(
          bookingId: widget.bookingId,
          parkingSpot: widget.parkingSpot,
          vehicleNumber: widget.vehicleNumber,
          vehicleType: widget.vehicleType,
        ),
      ),
    );
  }

  void _viewQRCode() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QRScannerScreen(),
      ),
    );
  }

  void _viewMyBookings() {
    Navigator.pushNamedAndRemoveUntil(context, '/bookings', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Confirmed'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                size: 80,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Booking Reserved!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your parking spot has been reserved with LKR ${widget.holdAmount.toInt()} hold amount',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),

            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Reservation Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow('Booking ID', widget.bookingId),
                    _buildDetailRow('Parking Spot', widget.parkingSpot.name),
                    _buildDetailRow('Location', widget.parkingSpot.location),
                    _buildDetailRow('Vehicle', '${widget.vehicleType} - ${widget.vehicleNumber}'),
                    _buildDetailRow('Price Rate', 'LKR ${widget.parkingSpot.pricePerHour.toInt()}/hour'),
                    _buildDetailRow('Hold Amount', 'LKR ${widget.holdAmount.toInt()}', isHold: true),
                    _buildDetailRow('Status', 'Reserved (Hold Active)', isStatus: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'QR Code Instructions',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.shade100),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.qr_code, color: Colors.green.shade700, size: 20),
                              const SizedBox(width: 8),
                              const Text(
                                'Smart QR Code System',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '• Scan QR code at ENTRANCE to start parking session\n'
                            '• LKR ${widget.holdAmount.toInt()} hold amount returned immediately\n'
                            '• Scan QR code at EXIT to calculate final payment\n'
                            '• Pay only for actual parking time used\n'
                            '• Automatic payment from your wallet\n'
                            '• Minimum charge: 1 hour',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.green.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'How It Works',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildStep('1. Navigate to Parking', 'Use navigation to find your reserved spot'),
                    _buildStep('2. Scan QR Code at ENTRANCE', 'Scan to start parking session and get hold amount back'),
                    _buildStep('3. Park Your Vehicle', 'Your vehicle is now securely parked'),
                    _buildStep('4. Scan QR Code at EXIT', 'Scan to calculate final payment based on actual time'),
                    _buildStep('5. Automatic Payment', 'Pay only for actual time used from your wallet'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _startNavigation,
                    style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF008000),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.navigation),
                    label: const Text(
                      'Start Navigation',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _viewQRCode,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.qr_code_2),
                    label: const Text(
                      'Show QR Scanner',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _viewMyBookings,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.history),
                    label: const Text(
                      'Booking History',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isStatus = false, bool isHold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isStatus ? Colors.green : 
                    isHold ? Colors.orange : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(String step, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.green.shade100,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                step.split('.')[0],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.split('.')[1].trim(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}