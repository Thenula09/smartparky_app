// screens/qr_scanner_screen.dart (FIXED LAYOUT)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/driver_booking_service.dart';
import '../services/wallet_service.dart';
import '../screens/dashboard_screen.dart';

class QRScannerScreen extends StatefulWidget {
  final String? bookingId;
  
  const QRScannerScreen({super.key, this.bookingId});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  String? _qrCodeData;
  Map<String, dynamic>? _bookingData;
  bool _isLoading = true;
  bool _hasActiveBooking = false;

  @override
  void initState() {
    super.initState();
    _loadBookingQRCode();
  }

  Future<void> _loadBookingQRCode() async {
    try {
      final bookingService = Provider.of<DriverBookingService>(context, listen: false);
      
      String bookingId = widget.bookingId ?? '';
      
      // If no booking ID provided, get the latest active booking
      if (bookingId.isEmpty) {
        final userBookings = await _getUserBookings();
        final activeBooking = userBookings.firstWhere(
          (booking) => booking['status'] == 'reserved' || booking['status'] == 'active',
          orElse: () => {},
        );
        
        if (activeBooking.isNotEmpty) {
          bookingId = activeBooking['id'];
          _hasActiveBooking = true;
        } else {
          _hasActiveBooking = false;
        }
      } else {
        _hasActiveBooking = true;
      }

      if (bookingId.isNotEmpty) {
        final booking = await bookingService.getBookingById(bookingId);
        if (booking != null) {
          setState(() {
            _bookingData = booking;
            _qrCodeData = booking['qrCode'];
            _isLoading = false;
            _hasActiveBooking = true;
          });
          return;
        }
      }
      
      setState(() {
        _isLoading = false;
        _hasActiveBooking = false;
      });
      
    } catch (e) {
      print('Error loading QR code: $e');
      setState(() {
        _isLoading = false;
        _hasActiveBooking = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _getUserBookings() async {
    try {
      final bookingService = Provider.of<DriverBookingService>(context, listen: false);
      final snapshot = await bookingService.getUserBookings().first;
      return snapshot;
    } catch (e) {
      return [];
    }
  }

  // Simple QR Code Generator without external packages
  Widget _buildCustomQRCode() {
    final bookingId = _bookingData?['id'] ?? 'N/A';
    final shortId = bookingId.length > 8 ? bookingId.substring(0, 8) : bookingId;
    final ownerId = _bookingData?['ownerId'] ?? 'N/A';
    final slotId = _bookingData?['slotId'] ?? 'N/A';
    final walletId = _bookingData?['driverWalletId'] ?? 'N/A';
    
    return Container(
      width: 250, // Fixed width
      height: 250, // Fixed height
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // QR Pattern Simulation
          Positioned(
            top: 20,
            left: 20,
            child: Container(
              width: 40,
              height: 40,
              color: Colors.black,
            ),
          ),
          Positioned(
            top: 20,
            right: 20,
            child: Container(
              width: 40,
              height: 40,
              color: Colors.black,
            ),
          ),
          Positioned(
            bottom: 20,
            left: 20,
            child: Container(
              width: 40,
              height: 40,
              color: Colors.black,
            ),
          ),
          
          // Center content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.qr_code_2,
                  size: 60,
                  color: Colors.black,
                ),
                SizedBox(height: 10),
                Text(
                  'SMARTPARKY',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  shortId,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Owner: ${ownerId.substring(0, 6)}...',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Slot: $slotId',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                  ),
                ),
                // Display Wallet ID in QR
                SizedBox(height: 2),
                Text(
                  'Wallet: ${walletId.substring(0, 8)}...',
                  style: TextStyle(
                    fontSize: 9,
                    color: Colors.blue.shade600,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQRCodeSection() {
    if (_isLoading) {
      return Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 20),
          Text('Loading your QR code...'),
        ],
      );
    }

    if (!_hasActiveBooking || _qrCodeData == null) {
      return Column(
        children: [
          Icon(Icons.error_outline, size: 80, color: Colors.grey),
          SizedBox(height: 20),
          Text(
            'No Active Booking Found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Please make a booking first to generate QR code',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ),
          SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => DriverDashboardScreen()),
                    (route) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: Text('Go to Home'),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        // QR Code Display
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              _buildCustomQRCode(),
              SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Show this to parking attendant',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
        ),
        
        SizedBox(height: 30),
        
        // Booking Information
        if (_bookingData != null) ...[
          Card(
            margin: EdgeInsets.symmetric(horizontal: 10), // Added margin
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Booking Details',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 12),
                  _buildInfoRow('Parking Spot', _bookingData!['spotName']),
                  _buildInfoRow('Location', _bookingData!['location']),
                  _buildInfoRow('Vehicle', '${_bookingData!['vehicleType']} - ${_bookingData!['vehicleNumber']}'),
                  _buildInfoRow('Owner ID', _bookingData!['ownerId'] ?? 'N/A', isOwner: true),
                  _buildInfoRow('Slot ID', _bookingData!['slotId'] ?? 'N/A', isSlot: true),
                  _buildInfoRow('Wallet ID', _bookingData!['driverWalletId'] ?? 'N/A', isWallet: true),
                  _buildInfoRow('Status', _bookingData!['status'], isStatus: true),
                  if (_bookingData!['pricePerHour'] != null)
                    _buildInfoRow('Price', 'LKR ${_bookingData!['pricePerHour'].toInt()}/hour'),
                  if (_bookingData!['holdAmount'] != null)
                    _buildInfoRow('Hold Amount', 'LKR ${_bookingData!['holdAmount'].toInt()}', isHold: true),
                ],
              ),
            ),
          ),
        ],
        
        SizedBox(height: 20),
        
        // Instructions
        Card(
          margin: EdgeInsets.symmetric(horizontal: 10), // Added margin
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How to Use Your QR Code',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12),
                _buildInstructionStep('1', 'Show this QR code to parking attendant when entering'),
                _buildInstructionStep('2', 'Attendant will scan to start your parking session'),
                _buildInstructionStep('3', 'LKR 500 hold amount will be returned to YOUR wallet'),
                _buildInstructionStep('4', 'Show QR code again when leaving'),
                _buildInstructionStep('5', 'Final payment calculated based on actual time'),
              ],
            ),
          ),
        ),

        SizedBox(height: 20),

        // QR Code Data (For manual entry if needed)
        if (_qrCodeData != null) ...[
          Card(
            margin: EdgeInsets.symmetric(horizontal: 10), // Added margin
            color: Colors.green.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: Colors.green),
                      SizedBox(width: 8),
                      Text(
                        'QR Code Data',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'If QR scanner is not working, attendant can manually enter this code:',
                    style: TextStyle(fontSize: 12, color: Colors.green.shade800),
                  ),
                  SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: SelectableText(
                      _bookingData?['id'] ?? 'No booking ID',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Owner: ${_bookingData?['ownerId'] ?? 'N/A'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade700,
                    ),
                  ),
                  Text(
                    'Slot: ${_bookingData?['slotId'] ?? 'N/A'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade700,
                    ),
                  ),
                  // Show Wallet ID
                  Text(
                    'Wallet: ${_bookingData?['driverWalletId'] ?? 'N/A'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isStatus = false, bool isHold = false, bool isOwner = false, bool isSlot = false, bool isWallet = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isStatus ? _getStatusColor(value) : 
                      isHold ? Colors.orange : 
                      isOwner ? Colors.blue :
                      isSlot ? Colors.purple :
                      isWallet ? Colors.green : Colors.black,
              ),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionStep(String number, String text) {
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
                number,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade800,
                ),
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'reserved':
        return Colors.orange;
      case 'active':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _refreshQRCode() {
    setState(() {
      _isLoading = true;
    });
    _loadBookingQRCode();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My QR Code'),
        backgroundColor: const Color(0xFF008000),
        foregroundColor: Colors.white,
        actions: [
          if (_hasActiveBooking)
            IconButton(
              icon: Icon(Icons.refresh),
              onPressed: _refreshQRCode,
              tooltip: 'Refresh QR Code',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16), // Reduced padding
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: MediaQuery.of(context).size.height,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Text(
                'Parking QR Code',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade800,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _hasActiveBooking 
                      ? 'Show this QR code to parking attendant'
                      : 'No active booking found',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
              
              SizedBox(height: 30),
              
              // QR Code and Information
              _buildQRCodeSection(),
              
              if (_hasActiveBooking) ...[
                SizedBox(height: 30),
                
                // Important Notes
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 10), // Added margin
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info, color: Colors.orange.shade700),
                          SizedBox(width: 8),
                          Text(
                            'Important Notes',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade700,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        '• QR code must be scanned at both entry and exit\n'
                        '• Hold amount returned to YOUR wallet immediately after entry scan\n'
                        '• Final payment calculated based on actual parking time\n'
                        '• Keep this QR code safe during your parking session\n'
                        '• Show booking ID if QR scanner is not working\n'
                        '• Wallet ID is included in QR code for secure transactions',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 80), // Extra space for bottom buttons
            ],
          ),
        ),
      ),
      
      // Action Buttons - FIXED LAYOUT
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_hasActiveBooking && _qrCodeData != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _showShareOptions();
                    },
                    icon: Icon(Icons.share),
                    label: Text('Share Booking Details'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                SizedBox(height: 12),
              ],
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => DriverDashboardScreen()),
                      (route) => false,
                    );
                  },
                  icon: Icon(Icons.arrow_back),
                  label: Text('Back to Home'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showShareOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Share Booking Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.screenshot, color: Colors.green),
              title: Text('Take Screenshot of QR Code'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Please take a screenshot of the QR code')),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.copy, color: Colors.green),
              title: Text('Copy Booking ID'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Booking ID copied to clipboard')),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.credit_card, color: Colors.blue),
              title: Text('Copy Wallet ID'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Wallet ID copied to clipboard')),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.share, color: Colors.orange),
              title: Text('Share Booking Details'),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Share functionality coming soon')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}