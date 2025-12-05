// screens/booking_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/parking_spot.dart';
import '../services/driver_booking_service.dart';
import '../services/wallet_service.dart';
import 'booking_confirmation_screen.dart';

class BookingScreen extends StatefulWidget {
  final ParkingSpot spot;
  final String vehicleType;
  final String vehicleNumber;

  const BookingScreen({
    Key? key,
    required this.spot,
    required this.vehicleType,
    required this.vehicleNumber,
  }) : super(key: key);

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  bool _isLoading = false;
  bool _balanceLoading = true;
  String _selectedPaymentMethod = 'wallet_hold';

  final double _holdAmount = 100.0;
  late WalletService _walletService;
  late DriverBookingService _bookingService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeServices();
    });
  }

  Future<void> _initializeServices() async {
    try {
      final walletService = Provider.of<WalletService>(context, listen: false);
      final bookingService = Provider.of<DriverBookingService>(context, listen: false);
      
      _walletService = walletService;
      _bookingService = bookingService;

      await _initializeWallet();
    } catch (e) {
      print('Error initializing services: $e');
      setState(() {
        _balanceLoading = false;
      });
    }
  }

  Future<void> _initializeWallet() async {
    try {
      print('Initializing wallet...');
      
      await _walletService.initializeWallet();
      await _walletService.getWalletBalance();
      await _walletService.getAvailableBalance();
      
      setState(() {
        _balanceLoading = false;
      });
      
      print('Wallet initialization completed');
      print('🆔 Wallet ID: ${_walletService.walletId}');
    } catch (e) {
      print('Error initializing wallet: $e');
      setState(() {
        _balanceLoading = false;
      });
    }
  }

  Future<void> _confirmBooking() async {
    if (_selectedPaymentMethod == 'wallet_hold') {
      await _processWalletHoldBooking();
    }
  }

  Future<void> _processWalletHoldBooking() async {
    await _walletService.forceRefresh();
    
    final canPlaceHold = await _walletService.canPlaceHold(_holdAmount);
    if (!canPlaceHold) {
      final availableBalance = await _walletService.getAvailableBalance();
      final totalBalance = await _walletService.getWalletBalance();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Insufficient available balance for reservation hold.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              Text('Required: LKR ${_holdAmount.toStringAsFixed(2)}'),
              Text('Available: LKR ${availableBalance.toStringAsFixed(2)}'),
              Text('Total Balance: LKR ${(totalBalance ?? 0.0).toStringAsFixed(2)}'),
              if (_walletService.walletId != null)
                Text('Wallet ID: ${_walletService.walletId}'),
            ],
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 5),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      
      if (user != null) {
        final tempBookingId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
        
        final holdPlaced = await _walletService.placeHold(
          _holdAmount,
          tempBookingId,
          'Reservation hold for ${widget.spot.name}',
        );

        if (holdPlaced) {
          // Pass wallet ID to booking creation
          final bookingResult = await _bookingService.createBookingWithWalletHold(
            parkingSpotId: widget.spot.id,
            spotName: widget.spot.name,
            location: widget.spot.location,
            vehicleNumber: widget.vehicleNumber,
            vehicleType: widget.vehicleType,
            holdAmount: _holdAmount,
            pricePerHour: widget.spot.pricePerHour,
            ownerId: widget.spot.ownerId,
            slotId: widget.spot.slotId,
            driverWalletId: _walletService.walletId!,
          );

          if (bookingResult['success'] == true) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => BookingConfirmationScreen(
                  bookingId: bookingResult['bookingId'],
                  parkingSpot: widget.spot,
                  vehicleNumber: widget.vehicleNumber,
                  vehicleType: widget.vehicleType,
                  holdAmount: _holdAmount,
                ),
              ),
            );
          } else {
            throw Exception('Failed to create booking');
          }
        }
      }
    } catch (e) {
      print('Booking error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booking failed: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildBalanceInfo() {
    if (_balanceLoading) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('Loading wallet balance...'),
          ],
        ),
      );
    }

    return FutureBuilder<double>(
      future: _walletService.getAvailableBalance(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text('Calculating available balance...'),
              ],
            ),
          );
        }

        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade100),
            ),
            child: Row(
              children: [
                Icon(Icons.error, color: Colors.red, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Error loading balance: ${snapshot.error}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.red.shade700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final availableBalance = snapshot.data ?? 0.0;
        final canBook = availableBalance >= _holdAmount;
        
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: canBook ? Colors.green.shade50 : Colors.orange.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: canBook ? Colors.green.shade100 : Colors.orange.shade100,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet, 
                    color: canBook ? Colors.green : Colors.orange, 
                    size: 16
                  ),
                  SizedBox(width: 8),
                  Text(
                    'SmartParky Wallet Hold',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: canBook ? Colors.green : Colors.orange,
                    ),
                  ),
                  Spacer(),
                  if (canBook)
                    Icon(Icons.check_circle, color: Colors.green, size: 20)
                  else
                    Icon(Icons.warning, color: Colors.orange, size: 20),
                ],
              ),
              SizedBox(height: 8),
              Text(
                'Available Balance: LKR ${availableBalance.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                ),
              ),
              // Show Wallet ID
              if (_walletService.walletId != null) ...[
                SizedBox(height: 4),
                Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.credit_card, size: 12, color: Colors.grey.shade600),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Wallet ID: ${_walletService.walletId!.substring(0, 16)}...',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                            fontFamily: 'Monospace',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!canBook) ...[
                SizedBox(height: 4),
                Text(
                  'Total Balance: LKR ${(_walletService.balance ?? 0.0).toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'You need LKR ${_holdAmount.toStringAsFixed(2)} available for reservation hold',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.orange.shade700,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _refreshBalance() {
    if (!_balanceLoading) {
      setState(() {
        _balanceLoading = true;
      });
      _initializeWallet();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm Booking'),
        backgroundColor: const Color(0xFF008000),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _refreshBalance,
            tooltip: 'Refresh Balance',
          ),
        ],
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.spot.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      widget.spot.location,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.star, size: 16, color: Colors.orange.shade600),
                        SizedBox(width: 4),
                        Text('${widget.spot.rating} (${widget.spot.totalReviews} reviews)'),
                      ],
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.attach_money, size: 16, color: Colors.green.shade600),
                        SizedBox(width: 4),
                        Text(
                          'LKR ${widget.spot.pricePerHour.toInt()}/hour',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.person, size: 16, color: Colors.blue.shade600),
                        SizedBox(width: 4),
                        Text(
                          'Owner: ${(widget.spot.ownerId ?? 'unknown').substring(0, 8)}...',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.local_parking, size: 16, color: Colors.purple.shade600),
                        SizedBox(width: 4),
                        Text(
                          'Slot: ${widget.spot.slotId ?? 'unknown'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.purple.shade700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 20),
            
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      _getVehicleIcon(),
                      size: 40,
                      color: Colors.green.shade700,
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.vehicleType.toUpperCase()} Vehicle',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Plate: ${widget.vehicleNumber}',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 20),

            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Payment Method',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),
                    _buildBalanceInfo(),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 20),
            
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reservation Information',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),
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
                              Icon(Icons.security, color: Colors.green.shade700, size: 16),
                              SizedBox(width: 8),
                              const Text(
                                'LKR 500 Hold Amount',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text(
                            '• LKR 500 held as reservation security\n'
                            '• Amount returned to YOUR wallet when you scan QR code at entry\n'
                            '• Pay only for actual parking time used\n'
                            '• Automatic payment from your wallet\n'
                            '• Scan QR at exit for final payment calculation\n'
                            '• No-show fee: LKR 500 (LKR 250 owner + LKR 250 admin)',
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
            
            SizedBox(height: 30),
            
            FutureBuilder<double>(
              future: _walletService.getAvailableBalance(),
              builder: (context, snapshot) {
                final availableBalance = snapshot.data ?? 0.0;
                final canBook = availableBalance >= _holdAmount;
                
                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading || !canBook ? null : _confirmBooking,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canBook ? Colors.green : Colors.grey,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            canBook 
                                ? 'Reserve with LKR 500 Hold'
                                : 'Insufficient Available Balance',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                );
              },
            ),
            
            SizedBox(height: 16),
            
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isLoading ? null : () {
                  Navigator.pop(context);
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getVehicleIcon() {
    switch (widget.vehicleType.toLowerCase()) {
      case 'car':
        return Icons.directions_car;
      case 'bike':
        return Icons.motorcycle;
      case 'bus':
        return Icons.directions_bus;
      default:
        return Icons.directions_car;
    }
  }
}