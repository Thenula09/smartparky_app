import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --------------------------------------------------------------------------
// OrderHistoryScreen Class
// Displays a list of payments/orders for the currently authenticated space owner.
// Fetches data from the 'space_owner_payments' Firestore collection.
// --------------------------------------------------------------------------

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Get the ID of the currently logged-in user (the space owner)
    final ownerId = FirebaseAuth.instance.currentUser?.uid;

    print('🔍 [ORDER HISTORY] Current Owner ID: $ownerId');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Order History'),
        backgroundColor: const Color(0xFF11998E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // 1. Setup the Firestore Query Stream
        stream: FirebaseFirestore.instance
            .collection('space_owner_payments')
            .where('ownerId', isEqualTo: ownerId) // Filter by the owner's ID
            .orderBy('completedAt', descending: true) // Order by latest completion
            .snapshots(),
        
        builder: (context, snapshot) {
          print(
              '📊 [ORDER HISTORY] Connection State: ${snapshot.connectionState}');

          // --- Handling Loading State ---
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF11998E), Color(0xFF38EF7D)],
                ),
              ),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            );
          }

          // --- Handling Error State ---
          if (snapshot.hasError) {
            print('❌ [ORDER HISTORY] Error: ${snapshot.error}');
            return Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF11998E), Color(0xFF38EF7D)],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 64, color: Colors.white),
                    const SizedBox(height: 16),
                    Text(
                      'Error loading data.',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            );
          }

          final payments = snapshot.data?.docs ?? [];

          print('📦 [ORDER HISTORY] Total payments found: ${payments.length}');

          // --- Calculate total revenue ---
          double totalRevenue = 0;
          for (var doc in payments) {
            final data = doc.data() as Map<String, dynamic>;
            // Safely convert the 'amount' field (which might be int or double)
            final amount = (data['amount'] as num?)?.toDouble() ?? 0; 
            totalRevenue += amount;
          }

          print('💵 [ORDER HISTORY] Total Revenue: Rs. $totalRevenue');

          // --- Main Content Display ---
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF11998E), Color(0xFF38EF7D)],
              ),
            ),
            child: SafeArea(
              // --- Handling Empty State ---
              child: payments.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 80,
                            color: Colors.white.withOpacity(0.5),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No Payment History',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Completed bookings will appear here',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    )
                  // --- Displaying Payments List ---
                  : ListView(
                      padding: const EdgeInsets.all(16.0),
                      children: [
                        // Revenue Summary Card
                        _buildRevenueSummaryCard(totalRevenue, payments.length),
                        const SizedBox(height: 16),
                        const Text(
                          'Individual Orders',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Payment List: Maps each document to a Payment Card widget
                        ...payments.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          return _buildPaymentCard(context, doc.id, data);
                        }).toList(),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }

  // --------------------------------------------------------------------------
  // Private Widget Helpers
  // --------------------------------------------------------------------------

  Widget _buildRevenueSummaryCard(double totalRevenue, int orderCount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.account_balance_wallet,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Revenue',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rs. ${totalRevenue.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                '$orderCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Orders',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(
      BuildContext context, String paymentId, Map<String, dynamic> data) {
    final amount = (data['amount'] as num?)?.toDouble() ?? 0;
    final paymentMethod = data['paymentMethod'] as String? ?? 'N/A';
    final driverName = data['driverName'] as String? ?? 'Unknown';
    final vehicleNumber = data['vehicleNumber'] as String? ?? 'N/A';
    final slotId = data['slotId'] as String? ?? 'N/A';
    final completedAt = data['completedAt'] as Timestamp?;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showPaymentDetails(context, paymentId, data),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            // Display the Driver Name
                            driverName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.directions_car,
                                size: 14,
                                color: Colors.white.withOpacity(0.7),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                // Display the Vehicle Number
                                vehicleNumber,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          // Display the Payment Amount
                          'Rs. ${amount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF38EF7D), // Green accent color
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                // Payment Method Icon
                                paymentMethod.toLowerCase() == 'cash'
                                    ? Icons.money
                                    : Icons.credit_card,
                                size: 12,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                // Display the Payment Method
                                paymentMethod.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(color: Colors.white.withOpacity(0.3)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.location_on,
                        size: 14, color: Colors.white.withOpacity(0.7)),
                    const SizedBox(width: 4),
                    Text(
                      // Display the Slot Number
                      'Slot: ${_extractSlotNumber(slotId)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.access_time,
                        size: 14, color: Colors.white.withOpacity(0.7)),
                    const SizedBox(width: 4),
                    Text(
                      // Display the Completion Time
                      _formatTimestamp(completedAt),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // Private Function: Show Payment Details Dialog
  // --------------------------------------------------------------------------

  void _showPaymentDetails(
      BuildContext context, String paymentId, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF11998E).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.receipt_long,
                color: Color(0xFF11998E),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Payment Details',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Payment ID', paymentId.substring(0, 8)),
              _buildDetailRow('Booking ID',
                  (data['bookingId'] ?? 'N/A').toString().substring(0, 8)),
              const SizedBox(height: 12),
              const Text(
                'Driver Information',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              _buildDetailRow('Name', data['driverName'] ?? 'N/A'),
              _buildDetailRow('Phone', data['driverPhone'] ?? 'N/A'),
              const SizedBox(height: 12),
              const Text(
                'Vehicle Information',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              _buildDetailRow('Type', data['vehicleType'] ?? 'N/A'),
              _buildDetailRow('Number', data['vehicleNumber'] ?? 'N/A'),
              const SizedBox(height: 12),
              const Text(
                'Parking Information',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              _buildDetailRow(
                  'Slot ID', _extractSlotNumber(data['slotId'] ?? 'N/A')),
              // Displaying various timestamps from the Firestore document
              _buildDetailRow(
                  'Start Time', _formatTimestamp(data['startTime'])),
              _buildDetailRow('End Time', _formatTimestamp(data['endTime'])),
              _buildDetailRow(
                  'Scanned At', _formatTimestamp(data['scannedAt'])),
              _buildDetailRow(
                  'Activated At', _formatTimestamp(data['activatedAt'])),
              _buildDetailRow(
                  'Completed At', _formatTimestamp(data['completedAt'])),
              const SizedBox(height: 12),
              const Text(
                'Payment Information',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              _buildDetailRow('Amount', 'Rs. ${data['amount'] ?? 0}'),
              _buildDetailRow('Method',
                  (data['paymentMethod'] ?? 'N/A').toString().toUpperCase()),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF11998E).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Color(0xFF11998E),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Payment completed on ${_formatTimestamp(data['completedAt'])}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF11998E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Close', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // General Utility Helpers
  // --------------------------------------------------------------------------

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2C3E50),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Formats a Firestore Timestamp or String into a readable date/time string.
  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'N/A';

    try {
      DateTime dateTime;
      if (timestamp is Timestamp) {
        dateTime = timestamp.toDate();
      } else if (timestamp is String) {
        dateTime = DateTime.parse(timestamp);
      } else {
        return 'N/A';
      }

      // Format: DD/MM/YYYY HH:MM (e.g., 25/11/2025 04:24)
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'N/A';
    }
  }

  /// Extracts the simple slot number (e.g., '001') from a complex slot ID 
  /// (e.g., 'oeOmg9rumovfrPtv6RWWCsJFStw2_001').
  String _extractSlotNumber(String slotId) {
    if (slotId.contains('_')) {
      return slotId.split('_').last;
    }
    return slotId;
  }
}