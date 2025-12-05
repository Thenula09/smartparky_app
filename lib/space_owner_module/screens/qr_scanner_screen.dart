import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'my_bookings_screen.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController controller = MobileScannerController();
  String? scannedCode;
  bool isFlashOn = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    final String? code = capture.barcodes.first.rawValue;
    if (code != null && scannedCode == null) {
      setState(() {
        scannedCode = code;
      });
      _showResultDialog(code);
    }
  }

  void _showResultDialog(String code) {
    controller.stop();
    _processQRCode(code);
  }

  Future<void> _processQRCode(String qrData) async {
    print('📱 [QR SCAN] Raw QR Data: $qrData');

    try {
      // Parse QR data (expecting JSON format with bookingId)
      Map<String, dynamic> qrInfo;
      try {
        qrInfo = json.decode(qrData);
      } catch (e) {
        // If not JSON, try to extract bookingId directly
        qrInfo = {'bookingId': qrData};
      }

      final bookingId = qrInfo['bookingId'] as String?;
      if (bookingId == null) {
        _showErrorDialog('Invalid QR Code', 'Could not find booking ID');
        return;
      }

      print('🔍 [QR SCAN] Looking for booking ID: $bookingId');
      _showProcessingDialog();

      // Find booking in driver_bookings
      final bookingSnapshot = await FirebaseFirestore.instance
          .collection('driver_bookings')
          .doc(bookingId)
          .get();

      if (!bookingSnapshot.exists) {
        Navigator.pop(context); // Close processing dialog
        _showErrorDialog('Booking Not Found', 'This booking does not exist');
        return;
      }

      final bookingData = bookingSnapshot.data()!;
      print('📦 [QR SCAN] Booking Data: $bookingData');

      final paymentStatus = bookingData['paymentStatus'] as String?;
      final currentStatus = bookingData['status'] as String?;

      print(
          '📊 [QR SCAN] Current Status: $currentStatus, Payment Status: $paymentStatus');

      // Check current status to determine action
      print('🔀 [QR SCAN] Checking conditions...');
      print(
          '   Condition 1: currentStatus == "pending" && paymentStatus == "pending" = ${currentStatus == 'pending' && paymentStatus == 'pending'}');
      print(
          '   Condition 2: currentStatus == "accepted" && paymentStatus == "pending" = ${currentStatus == 'accepted' && paymentStatus == 'pending'}');
      print(
          '   Condition 3: currentStatus == "accepted" && paymentStatus == "hold_placed" = ${currentStatus == 'accepted' && paymentStatus == 'hold_placed'}');
      print(
          '   Condition 4: currentStatus == "accepted" && paymentStatus == "done" = ${currentStatus == 'accepted' && paymentStatus == 'done'}');
      print(
          '   Condition 5: currentStatus == "active" && paymentStatus == "done" = ${currentStatus == 'active' && paymentStatus == 'done'}');

      if (currentStatus == 'pending' && paymentStatus == 'pending') {
        // PENDING BOOKING: Update to accepted and payment to hold_placed first
        print('🔄 [QR SCAN] Pending booking - updating to accepted');

        await FirebaseFirestore.instance
            .collection('driver_bookings')
            .doc(bookingId)
            .update({
          'status': 'accepted',
          'paymentStatus': 'hold_placed',
          'acceptedAt': FieldValue.serverTimestamp(),
          'acceptedBy': FirebaseAuth.instance.currentUser?.uid,
        });

        print('✅ [QR SCAN] Payment status updated to done');

        Navigator.pop(context); // Close processing dialog
        Navigator.pop(context); // Close scanner

        // Navigate to Booking tab (index 0) with highlighted booking
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MyBookingsScreen(
              initialTabIndex: 0, // Booking tab (index 0)
              highlightedBookingId: bookingId,
              showCompleteExtendButtons: false,
            ),
          ),
        );
      } else if (currentStatus == 'accepted' && paymentStatus == 'pending') {
        // ACCEPTED BUT PAYMENT PENDING: Update payment to done
        print(
            '1️⃣ [QR SCAN] Accepted booking with pending payment - updating payment to done');

        // Update only paymentStatus to done (status remains 'accepted')
        await FirebaseFirestore.instance
            .collection('driver_bookings')
            .doc(bookingId)
            .update({
          'paymentStatus': 'done',
          'scannedAt': FieldValue.serverTimestamp(),
          'scannedBy': FirebaseAuth.instance.currentUser?.uid,
        });

        print('✅ [QR SCAN] Payment status updated to done');

        Navigator.pop(context); // Close processing dialog
        Navigator.pop(context); // Close scanner

        // Navigate to Booking tab (index 1) with highlighted booking
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MyBookingsScreen(
              initialTabIndex: 1, // Booking tab (index 1)
              highlightedBookingId: bookingId,
              showCompleteExtendButtons: false,
            ),
          ),
        );
      } else if (currentStatus == 'accepted' &&
          paymentStatus == 'hold_placed') {
        // FIRST SCAN: Release hold amount and update paymentStatus to done
        print('1️⃣ [QR SCAN] First scan - releasing hold amount');

        final holdAmount =
            (bookingData['holdAmount'] as num?)?.toDouble() ?? 0.0;
        final driverId = bookingData['userId'] as String?;
        final holdAmountAddedToSales =
            bookingData['holdAmountAddedToSales'] ?? false;
        final holdAmountInSales =
            (bookingData['holdAmountInSales'] as num?)?.toDouble() ?? 0.0;

        // Get space owner ID
        final ownerId = FirebaseAuth.instance.currentUser?.uid;

        // AUTOMATICALLY REMOVE amount from sales on first scan
        if (holdAmountAddedToSales &&
            holdAmountInSales > 0 &&
            ownerId != null) {
          print('💰 [QR SCAN] Auto-removing LKR $holdAmountInSales from sales');

          final ownerDoc = await FirebaseFirestore.instance
              .collection('space_owners')
              .doc(ownerId)
              .get();

          if (ownerDoc.exists) {
            final currentSales =
                (ownerDoc.data()?['totalSales'] as num?)?.toDouble() ?? 0.0;
            final newSales = currentSales - holdAmountInSales;

            await FirebaseFirestore.instance
                .collection('space_owners')
                .doc(ownerId)
                .update({
              'totalSales': newSales,
              'lastSaleAmount': -holdAmountInSales,
              'lastSaleAt': FieldValue.serverTimestamp(),
            });

            print(
                '✅ [QR SCAN] Removed LKR $holdAmountInSales from sales (New total: LKR $newSales)');
          }

          // Send notification to space owner - Removed Amount
          await FirebaseFirestore.instance
              .collection('space_owner_notifications')
              .add({
            'spaceOwnerId': ownerId,
            'title': 'First Scan - Amount Removed',
            'message':
                'Removed LKR ${holdAmountInSales.toStringAsFixed(2)} from sales (sent to driver)',
            'amount': -holdAmountInSales, // Negative to indicate removal
            'bookingId': bookingId,
            'type': 'sale_removed',
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        // Release hold amount to driver's wallet
        if (holdAmount > 0 && driverId != null) {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(driverId)
              .get();

          if (userDoc.exists) {
            final currentBalance =
                (userDoc.data()?['walletBalance'] as num?)?.toDouble() ?? 0.0;
            await FirebaseFirestore.instance
                .collection('users')
                .doc(driverId)
                .update({
              'walletBalance': currentBalance + holdAmount,
            });

            // Create notification for driver
            await FirebaseFirestore.instance
                .collection('user_notifications')
                .add({
              'userId': driverId,
              'title': 'Hold Amount Released',
              'message':
                  'LKR ${holdAmount.toStringAsFixed(2)} has been released to your wallet',
              'amount': holdAmount,
              'bookingId': bookingId,
              'type': 'hold_released',
              'read': false,
              'createdAt': FieldValue.serverTimestamp(),
            });

            print('💰 [QR SCAN] Released LKR $holdAmount to driver $driverId');
          }
        }

        // Update only paymentStatus to done (status remains 'accepted')
        await FirebaseFirestore.instance
            .collection('driver_bookings')
            .doc(bookingId)
            .update({
          'paymentStatus': 'done',
          'scannedAt': FieldValue.serverTimestamp(),
          'scannedBy': FirebaseAuth.instance.currentUser?.uid,
          'holdAmountAddedToSales': false, // Mark as removed from sales
          'holdAmountRemovedFromSales': true,
          'holdAmountRemovedAt': FieldValue.serverTimestamp(),
          'holdReleased': true,
          'holdReleasedAt': FieldValue.serverTimestamp(),
        });

        print('✅ [QR SCAN] Payment status updated to done and hold released');

        Navigator.pop(context); // Close processing dialog
        Navigator.pop(context); // Close scanner

        // Navigate to Booking tab (index 1) with highlighted booking
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MyBookingsScreen(
              initialTabIndex: 1, // Booking tab (index 1)
              highlightedBookingId: bookingId,
              showCompleteExtendButtons: false,
            ),
          ),
        );
      } else if (currentStatus == 'accepted' && paymentStatus == 'done') {
        // FIRST SCAN (Already scanned once): Navigate to Booking tab
        print(
            '1️⃣ [QR SCAN] First scan (payment already done) - navigating to Booking tab');

        Navigator.pop(context); // Close processing dialog
        Navigator.pop(context); // Close scanner

        // Navigate to Booking tab (index 1) with highlighted booking
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MyBookingsScreen(
              initialTabIndex: 1, // Booking tab (index 1)
              highlightedBookingId: bookingId,
              showCompleteExtendButtons: false,
            ),
          ),
        );
      } else if (currentStatus == 'active' && paymentStatus == 'done') {
        // SECOND SCAN: Navigate to Now tab with booking highlighted
        print('2️⃣ [QR SCAN] Second scan - navigating to Now tab');

        Navigator.pop(context); // Close processing dialog
        Navigator.pop(context); // Close scanner

        // Navigate to MyBookingsScreen with Now tab selected and booking highlighted
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => MyBookingsScreen(
              initialTabIndex: 0, // Now tab (index 0)
              highlightedBookingId: bookingId,
              showCompleteExtendButtons: true,
            ),
          ),
        );
      } else {
        // Invalid state
        Navigator.pop(context);
        _showErrorDialog(
          'Invalid Booking Status',
          'Status: $currentStatus\nPayment: $paymentStatus\n\nCannot process this booking.',
        );
      }
    } catch (e) {
      print('❌ [QR SCAN] Error: $e');
      Navigator.pop(context); // Close processing dialog if open
      _showErrorDialog('Error', 'Failed to process QR code: $e');
    }
  }

  void _showProcessingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                color: Color(0xFF11998E),
              ),
              const SizedBox(height: 20),
              const Text(
                'Processing QR Code...',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showErrorDialog(String title, String message) {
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
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline,
                color: Colors.red,
              ),
            ),
            const SizedBox(width: 12),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                scannedCode = null;
              });
              controller.start();
            },
            child: const Text(
              'Scan Again',
              style: TextStyle(color: Color(0xFF11998E)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Close',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleFlash() async {
    await controller.toggleTorch();
    setState(() {
      isFlashOn = !isFlashOn;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'Scan QR Code',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              isFlashOn ? Icons.flash_on : Icons.flash_off,
              color: Colors.white,
            ),
            onPressed: _toggleFlash,
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: ScannerOverlayPainter(),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Align QR code within frame to scan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    const cutOutSize = 300.0;
    final cutOutRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: cutOutSize,
        height: cutOutSize,
      ),
      const Radius.circular(20),
    );

    final cutOutPath = Path()..addRRect(cutOutRect);

    final overlayPath =
        Path.combine(PathOperation.difference, backgroundPath, cutOutPath);
    canvas.drawPath(overlayPath, paint);

    final borderPaint = Paint()
      ..color = const Color(0xFF11998E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;

    const borderLength = 40.0;
    final borderPath = Path()
      // Top-left corner
      ..moveTo(cutOutRect.left, cutOutRect.top + borderLength)
      ..lineTo(cutOutRect.left, cutOutRect.top)
      ..lineTo(cutOutRect.left + borderLength, cutOutRect.top)
      // Top-right corner
      ..moveTo(cutOutRect.right - borderLength, cutOutRect.top)
      ..lineTo(cutOutRect.right, cutOutRect.top)
      ..lineTo(cutOutRect.right, cutOutRect.top + borderLength)
      // Bottom-right corner
      ..moveTo(cutOutRect.right, cutOutRect.bottom - borderLength)
      ..lineTo(cutOutRect.right, cutOutRect.bottom)
      ..lineTo(cutOutRect.right - borderLength, cutOutRect.bottom)
      // Bottom-left corner
      ..moveTo(cutOutRect.left + borderLength, cutOutRect.bottom)
      ..lineTo(cutOutRect.left, cutOutRect.bottom)
      ..lineTo(cutOutRect.left, cutOutRect.bottom - borderLength);

    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
