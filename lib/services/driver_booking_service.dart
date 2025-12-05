// services/driver_booking_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';

class DriverBookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Create booking with wallet hold - includes wallet ID in QR
  Future<Map<String, dynamic>> createBookingWithWalletHold({
    required String parkingSpotId,
    required String spotName,
    required String location,
    required String vehicleNumber,
    required String vehicleType,
    required double holdAmount,
    required double pricePerHour,
    required String ownerId,
    required String slotId,
    required String driverWalletId,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      final bookingId = _firestore.collection('driver_bookings').doc().id;
      
      // Generate QR code with wallet ID
      final qrCode = _generateQRCode(
        bookingId, 
        parkingSpotId, 
        user.uid, 
        pricePerHour, 
        ownerId, 
        slotId,
        driverWalletId
      );

      // Ensure driver's wallet exists
      await _ensureDriverWalletExists(user.uid, driverWalletId);

      final bookingData = {
        'id': bookingId,
        'driverId': user.uid,
        'driverWalletId': driverWalletId,
        'parkingSpotId': parkingSpotId,
        'slotId': slotId,
        'ownerId': ownerId,
        'vehicleNumber': vehicleNumber,
        'vehicleType': vehicleType,
        'spotName': spotName,
        'location': location,
        'pricePerHour': pricePerHour,
        'holdAmount': holdAmount,
        'status': 'reserved',
        'paymentMethod': 'wallet_hold',
        'paymentStatus': 'hold_placed',
        'qrCode': qrCode,
        'createdAt': FieldValue.serverTimestamp(),
        'holdExpiryTime': DateTime.now().add(const Duration(hours: 2)),
        'holdReturned': false,
      };

      print('📝 Creating booking with hold: $bookingId');
      print('👤 Driver ID: ${user.uid}');
      print('🆔 Driver Wallet ID: $driverWalletId');
      print('💰 Hold Amount: LKR $holdAmount');
      print('🅿️ Slot ID: $slotId');
      print('👑 Owner ID: $ownerId');
      
      await _firestore.collection('driver_bookings').doc(bookingId).set(bookingData);

      return {
        'success': true,
        'bookingId': bookingId,
        'qrCode': qrCode,
        'holdAmount': holdAmount,
        'driverWalletId': driverWalletId,
      };
    } catch (e) {
      print('❌ Error creating booking with hold: $e');
      throw Exception('Failed to create booking: $e');
    }
  }

  // Enhanced QR code generation with wallet ID
  String _generateQRCode(
    String bookingId, 
    String spotId, 
    String driverId, 
    double pricePerHour, 
    String ownerId, 
    String slotId,
    String walletId
  ) {
    final data = {
      'bookingId': bookingId,
      'spotId': spotId,
      'driverId': driverId,
      'ownerId': ownerId,
      'slotId': slotId,
      'walletId': walletId,
      'pricePerHour': pricePerHour,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'type': 'parking_booking'
    };
    return jsonEncode(data);
  }

  // Process entry scan - Return hold amount to DRIVER'S wallet using wallet ID
  Future<Map<String, dynamic>> processEntryScan(String bookingId, double? pricePerHour) async {
    try {
      final bookingDoc = await _firestore.collection('driver_bookings').doc(bookingId).get();
      if (!bookingDoc.exists) {
        throw Exception('Booking not found');
      }

      final bookingData = bookingDoc.data()!;
      final currentStatus = bookingData['status'];
      final holdAmount = bookingData['holdAmount'] ?? 500.0;
      final driverId = bookingData['driverId'];
      final driverWalletId = bookingData['driverWalletId'];
      final ownerId = bookingData['ownerId'];
      final slotId = bookingData['slotId'];
      final actualPricePerHour = pricePerHour ?? bookingData['pricePerHour'] ?? 100.0;

      if (currentStatus != 'reserved') {
        throw Exception('Invalid booking status for entry: $currentStatus');
      }

      // Return hold amount to DRIVER'S wallet using wallet ID
      await _returnHoldAmountToDriver(bookingId, driverId, driverWalletId, holdAmount);

      // Start parking session with entry time
      final entryTime = DateTime.now();
      await _firestore.collection('driver_bookings').doc(bookingId).update({
        'status': 'active',
        'paymentStatus': 'hold_returned',
        'entryTime': FieldValue.serverTimestamp(),
        'actualEntryTime': entryTime,
        'qrScannedAt': FieldValue.serverTimestamp(),
        'holdReturned': true,
        'holdReturnedAt': FieldValue.serverTimestamp(),
        'pricePerHour': actualPricePerHour,
      });

      // Create parking session with entry time
      await _firestore.collection('parking_sessions').doc(bookingId).set({
        'bookingId': bookingId,
        'driverId': driverId,
        'driverWalletId': driverWalletId,
        'ownerId': ownerId,
        'slotId': slotId,
        'entryTime': FieldValue.serverTimestamp(),
        'actualEntryTime': entryTime,
        'status': 'active',
        'pricePerHour': actualPricePerHour,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Entry scan processed - hold amount returned to DRIVER');
      print('👤 Driver: $driverId');
      print('🆔 Wallet: $driverWalletId');
      print('💰 Amount: LKR $holdAmount');
      print('🅿️ Slot: $slotId');
      print('👑 Owner: $ownerId');

      return {
        'success': true,
        'message': 'Entry recorded successfully. LKR $holdAmount returned to your wallet.',
        'holdAmount': holdAmount,
        'driverId': driverId,
        'driverWalletId': driverWalletId,
      };
    } catch (e) {
      print('❌ Error processing entry scan: $e');
      throw Exception('Failed to process entry: $e');
    }
  }

  // Return hold amount to DRIVER'S wallet using wallet ID
  Future<void> _returnHoldAmountToDriver(
    String bookingId, 
    String driverId, 
    String walletId, 
    double holdAmount
  ) async {
    try {
      // Update driver's wallet balance using wallet ID
      await _updateDriverWalletBalance(driverId, walletId, holdAmount);

      // Create transaction record
      await _firestore.collection('wallet_transactions').add({
        'driverId': driverId,
        'walletId': walletId,
        'bookingId': bookingId,
        'type': 'hold_return',
        'amount': holdAmount,
        'description': 'Hold amount returned for booking $bookingId',
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('💰 Hold amount returned to DRIVER: LKR $holdAmount');
      print('👤 Driver: $driverId');
      print('🆔 Wallet: $walletId');

    } catch (e) {
      print('❌ Error returning hold amount to driver: $e');
      throw Exception('Failed to return hold amount to driver: $e');
    }
  }

  // Update driver's wallet balance using wallet ID
  Future<void> _updateDriverWalletBalance(String driverId, String walletId, double amount) async {
    try {
      final walletDoc = await _firestore.collection('driver_wallets').doc(driverId).get();
      
      if (walletDoc.exists) {
        final currentBalance = (walletDoc.data()?['balance'] ?? 0.0).toDouble();
        final newBalance = currentBalance + amount;
        
        await _firestore.collection('driver_wallets').doc(driverId).update({
          'balance': newBalance,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        
        print('💳 Driver wallet updated:');
        print('   Wallet ID: $walletId');
        print('   Driver ID: $driverId');
        print('   Previous: LKR $currentBalance');
        print('   Added: LKR $amount');
        print('   New Balance: LKR $newBalance');
      } else {
        // Create wallet with the provided wallet ID
        await _firestore.collection('driver_wallets').doc(driverId).set({
          'walletId': walletId,
          'balance': amount,
          'currency': 'LKR',
          'driverId': driverId,
          'createdAt': FieldValue.serverTimestamp(),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        
        print('💳 New wallet created for driver:');
        print('   Driver: $driverId');
        print('   Wallet ID: $walletId');
        print('   Initial Balance: LKR $amount');
      }
    } catch (e) {
      print('❌ Error updating driver wallet: $e');
      throw Exception('Failed to update driver wallet: $e');
    }
  }

  // Ensure driver has a wallet with specific wallet ID
  Future<void> _ensureDriverWalletExists(String driverId, String walletId) async {
    try {
      final walletDoc = await _firestore.collection('driver_wallets').doc(driverId).get();
      
      if (!walletDoc.exists) {
        await _firestore.collection('driver_wallets').doc(driverId).set({
          'walletId': walletId,
          'balance': 0.0,
          'currency': 'LKR',
          'driverId': driverId,
          'createdAt': FieldValue.serverTimestamp(),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        print('✅ New wallet created for driver: $driverId with ID: $walletId');
      } else {
        final existingWalletId = walletDoc.data()?['walletId'];
        print('✅ Wallet already exists for driver: $driverId');
        print('   Existing Wallet ID: $existingWalletId');
        print('   Requested Wallet ID: $walletId');
        
        // Update wallet ID if different (shouldn't happen but for safety)
        if (existingWalletId != walletId) {
          await _firestore.collection('driver_wallets').doc(driverId).update({
            'walletId': walletId,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
          print('🔄 Wallet ID updated to: $walletId');
        }
      }
    } catch (e) {
      print('❌ Error ensuring wallet exists: $e');
      throw Exception('Failed to ensure wallet exists: $e');
    }
  }

  // Parse QR code data - now includes wallet ID
  Map<String, dynamic>? parseQRCodeData(String qrData) {
    try {
      final data = jsonDecode(qrData);
      return {
        'bookingId': data['bookingId'],
        'spotId': data['spotId'],
        'driverId': data['driverId'],
        'ownerId': data['ownerId'],
        'slotId': data['slotId'],
        'walletId': data['walletId'],
        'pricePerHour': data['pricePerHour'],
        'type': data['type'],
        'timestamp': data['timestamp'],
      };
    } catch (e) {
      print('❌ Error parsing QR code data: $e');
      return null;
    }
  }

  // Process exit scan and calculate parking fee
  Future<Map<String, dynamic>> processExitScan(String bookingId, double? pricePerHour) async {
    try {
      final bookingDoc = await _firestore.collection('driver_bookings').doc(bookingId).get();
      if (!bookingDoc.exists) {
        throw Exception('Booking not found');
      }

      final bookingData = bookingDoc.data()!;
      final currentStatus = bookingData['status'];
      final driverId = bookingData['driverId'];
      final driverWalletId = bookingData['driverWalletId'];
      final ownerId = bookingData['ownerId'];
      final slotId = bookingData['slotId'];
      final entryTime = bookingData['actualEntryTime']?.toDate();
      final actualPricePerHour = pricePerHour ?? bookingData['pricePerHour'] ?? 100.0;

      if (currentStatus != 'active') {
        throw Exception('Invalid booking status for exit: $currentStatus');
      }

      if (entryTime == null) {
        throw Exception('Entry time not found for this booking');
      }

      // Calculate parking duration and fee
      final exitTime = DateTime.now();
      final parkingHours = _calculateActualHours(entryTime, exitTime);
      final parkingFee = parkingHours * actualPricePerHour;

      // Process final payment
      await _processFinalPayment(bookingId, bookingData, parkingFee, parkingHours, actualPricePerHour);

      print('✅ Exit scan processed - parking fee calculated: LKR $parkingFee');
      print('👤 Driver: $driverId');
      print('🆔 Wallet: $driverWalletId');
      print('👑 Owner: $ownerId');
      print('🅿️ Slot: $slotId');

      return {
        'success': true,
        'message': 'Exit recorded successfully. Parking fee calculated.',
        'parkingFee': parkingFee,
        'parkingHours': parkingHours,
        'driverWalletId': driverWalletId,
      };
    } catch (e) {
      print('❌ Error processing exit scan: $e');
      throw Exception('Failed to process exit: $e');
    }
  }

  // Enhanced hours calculation with minimum charge
  double _calculateActualHours(DateTime entryTime, DateTime exitTime) {
    final difference = exitTime.difference(entryTime);
    final minutes = difference.inMinutes;
    
    // Calculate hours with decimal
    double hours = minutes / 60.0;
    
    // Apply minimum charge (1 hour minimum)
    if (hours < 1.0) {
      hours = 1.0;
    }
    
    // Round up to nearest 0.5 hours for billing
    return (hours * 2).ceil() / 2.0;
  }

  // Enhanced final payment processing
  Future<void> _processFinalPayment(
      String bookingId, Map<String, dynamic> bookingData, double finalAmount, 
      double actualHours, double pricePerHour) async {
    try {
      final driverId = bookingData['driverId'];
      final driverWalletId = bookingData['driverWalletId'];
      final ownerId = bookingData['ownerId'];
      final slotId = bookingData['slotId'];
      final exitTime = DateTime.now();

      // Update booking with final details
      await _firestore.collection('driver_bookings').doc(bookingId).update({
        'status': 'completed',
        'paymentStatus': 'paid',
        'exitTime': FieldValue.serverTimestamp(),
        'actualExitTime': exitTime,
        'actualHours': actualHours,
        'finalAmount': finalAmount,
        'pricePerHour': pricePerHour,
      });

      // Update parking session with exit time
      await _firestore.collection('parking_sessions').doc(bookingId).update({
        'exitTime': FieldValue.serverTimestamp(),
        'actualExitTime': exitTime,
        'totalHours': actualHours,
        'finalAmount': finalAmount,
        'pricePerHour': pricePerHour,
        'status': 'completed',
      });

      // Deduct final payment from driver's wallet
      await _deductFinalPayment(driverId, driverWalletId, bookingId, finalAmount, actualHours);

      // Transfer to owner
      await _transferToOwner(bookingId, ownerId, slotId, finalAmount, actualHours);

    } catch (e) {
      print('❌ Error processing final payment: $e');
      throw Exception('Failed to process final payment: $e');
    }
  }

  // Deduct final payment from wallet
  Future<void> _deductFinalPayment(String driverId, String walletId, String bookingId, double finalAmount, double actualHours) async {
    try {
      final walletDoc = await _firestore.collection('driver_wallets').doc(driverId).get();
      final currentBalance = (walletDoc.data()?['balance'] ?? 0.0).toDouble();
      
      if (currentBalance < finalAmount) {
        throw Exception('Insufficient wallet balance for final payment');
      }

      final newBalance = currentBalance - finalAmount;

      await _firestore.collection('driver_wallets').doc(driverId).update({
        'balance': newBalance,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('wallet_transactions').add({
        'driverId': driverId,
        'walletId': walletId,
        'bookingId': bookingId,
        'type': 'payment',
        'amount': finalAmount,
        'previousBalance': currentBalance,
        'newBalance': newBalance,
        'description': 'Parking fee for ${actualHours.toStringAsFixed(1)} hours',
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('💳 Final payment deducted:');
      print('   Wallet ID: $walletId');
      print('   Amount: LKR $finalAmount');
      print('   Hours: $actualHours');
      print('   Previous Balance: LKR $currentBalance');
      print('   New Balance: LKR $newBalance');

    } catch (e) {
      print('❌ Error deducting final payment: $e');
      throw Exception('Failed to deduct final payment: $e');
    }
  }

  // Transfer final payment to owner
  Future<void> _transferToOwner(String bookingId, String ownerId, String slotId, 
                               double amount, double hours) async {
    try {
      // Get owner's current wallet balance
      final walletDoc = await _firestore.collection('owner_wallets').doc(ownerId).get();
      final currentBalance = (walletDoc.data()?['balance'] ?? 0.0).toDouble();
      final newBalance = currentBalance + amount;

      // Update owner's wallet
      await _firestore.collection('owner_wallets').doc(ownerId).update({
        'balance': newBalance,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Create earning transaction for owner
      await _firestore.collection('owner_transactions').add({
        'ownerId': ownerId,
        'bookingId': bookingId,
        'slotId': slotId,
        'type': 'parking_earning',
        'amount': amount,
        'previousBalance': currentBalance,
        'newBalance': newBalance,
        'description': 'Parking fee for ${hours.toStringAsFixed(1)} hours (Slot: $slotId)',
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Send notification to owner
      await _sendEarningNotificationToOwner(ownerId, bookingId, amount, slotId, hours);

      print('🏦 Transferred to owner:');
      print('   Owner ID: $ownerId');
      print('   Amount: LKR $amount');
      print('   Slot: $slotId');
      print('   Hours: $hours');

    } catch (e) {
      print('❌ Error transferring to owner: $e');
      throw Exception('Failed to transfer to owner: $e');
    }
  }

  // Send earning notification to owner
  Future<void> _sendEarningNotificationToOwner(String ownerId, String bookingId, 
                                             double amount, String slotId, double hours) async {
    try {
      await _firestore.collection('owner_notifications').add({
        'ownerId': ownerId,
        'bookingId': bookingId,
        'type': 'parking_earning',
        'title': 'Parking Earnings',
        'message': 'LKR $amount received for ${hours.toStringAsFixed(1)} hours parking (Slot: $slotId)',
        'amount': amount,
        'slotId': slotId,
        'hours': hours,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('📢 Earning notification sent to owner: $ownerId');
    } catch (e) {
      print('❌ Error sending earning notification to owner: $e');
    }
  }

  // Process no-show
  Future<void> processNoShow(String bookingId) async {
    try {
      final bookingDoc = await _firestore.collection('driver_bookings').doc(bookingId).get();
      if (!bookingDoc.exists) {
        throw Exception('Booking not found');
      }

      final bookingData = bookingDoc.data()!;
      final driverId = bookingData['driverId'];
      final driverWalletId = bookingData['driverWalletId'];
      final ownerId = bookingData['ownerId'];
      final slotId = bookingData['slotId'];
      final holdAmount = bookingData['holdAmount'] ?? 500.0;

      await _distributeNoShowAmount(bookingId, driverId, driverWalletId, ownerId, slotId, holdAmount);

      await _firestore.collection('driver_bookings').doc(bookingId).update({
        'status': 'no_show',
        'paymentStatus': 'hold_forfeited',
        'noShowProcessedAt': FieldValue.serverTimestamp(),
      });

      await _forfeitHoldTransactions(bookingId, driverId);

      print('❌ No-show processed - hold amount distributed');
      print('👤 Driver: $driverId');
      print('🆔 Wallet: $driverWalletId');

    } catch (e) {
      print('❌ Error processing no-show: $e');
      throw Exception('Failed to process no-show: $e');
    }
  }

  // Forfeit hold transactions
  Future<void> _forfeitHoldTransactions(String bookingId, String driverId) async {
    try {
      final holdTransactions = await _firestore
          .collection('wallet_transactions')
          .where('driverId', isEqualTo: driverId)
          .where('bookingId', isEqualTo: bookingId)
          .where('type', isEqualTo: 'hold')
          .where('status', isEqualTo: 'active')
          .get();

      for (final doc in holdTransactions.docs) {
        await doc.reference.update({
          'status': 'forfeited',
          'forfeitedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('❌ Error forfeiting hold transactions: $e');
    }
  }

  // Distribute no-show amount
  Future<void> _distributeNoShowAmount(
      String bookingId, String driverId, String walletId, String ownerId, String slotId, double holdAmount) async {
    try {
      final ownerAmount = 250.0;
      final adminAmount = 250.0;

      if (ownerId.isNotEmpty) {
        await _firestore.collection('owner_transactions').add({
          'ownerId': ownerId,
          'bookingId': bookingId,
          'slotId': slotId,
          'type': 'no_show_penalty',
          'amount': ownerAmount,
          'description': 'No-show penalty from driver for slot $slotId',
          'status': 'completed',
          'createdAt': FieldValue.serverTimestamp(),
        });

        await _updateOwnerWallet(ownerId, ownerAmount);
      }

      await _firestore.collection('admin_transactions').add({
        'bookingId': bookingId,
        'driverId': driverId,
        'driverWalletId': walletId,
        'type': 'no_show_penalty',
        'amount': adminAmount,
        'description': 'No-show penalty from driver',
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('💰 No-show amount distributed:');
      print('   Owner: LKR $ownerAmount');
      print('   Admin: LKR $adminAmount');
      print('   Driver Wallet: $walletId');

    } catch (e) {
      print('❌ Error distributing no-show amount: $e');
      throw Exception('Failed to distribute no-show amount: $e');
    }
  }

  // Update owner wallet
  Future<void> _updateOwnerWallet(String ownerId, double amount) async {
    try {
      final walletDoc = await _firestore.collection('owner_wallets').doc(ownerId).get();
      
      if (walletDoc.exists) {
        final currentBalance = (walletDoc.data()?['balance'] ?? 0.0).toDouble();
        await _firestore.collection('owner_wallets').doc(ownerId).update({
          'balance': currentBalance + amount,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore.collection('owner_wallets').doc(ownerId).set({
          'balance': amount,
          'currency': 'LKR',
          'createdAt': FieldValue.serverTimestamp(),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('❌ Error updating owner wallet: $e');
    }
  }

  // Check and process expired holds
  Future<void> processExpiredHolds() async {
    try {
      final now = DateTime.now();
      final expiredBookings = await _firestore
          .collection('driver_bookings')
          .where('status', isEqualTo: 'reserved')
          .where('holdExpiryTime', isLessThan: now)
          .get();

      for (final doc in expiredBookings.docs) {
        await processNoShow(doc.id);
      }

      print('🕒 Processed ${expiredBookings.docs.length} expired holds');
    } catch (e) {
      print('❌ Error processing expired holds: $e');
    }
  }

  // Get booking by ID
  Future<Map<String, dynamic>?> getBookingById(String bookingId) async {
    try {
      final doc = await _firestore.collection('driver_bookings').doc(bookingId).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      print('Error getting booking: $e');
      return null;
    }
  }

  // Get user's active bookings
  Stream<List<Map<String, dynamic>>> getUserBookings() {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    return _firestore
        .collection('driver_bookings')
        .where('driverId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            })
            .toList());
  }

  // Update booking status
  Future<void> updateBookingStatus(String bookingId, String status) async {
    try {
      await _firestore.collection('driver_bookings').doc(bookingId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Booking status updated: $bookingId -> $status');
    } catch (e) {
      print('❌ Error updating booking status: $e');
      throw Exception('Failed to update booking status: $e');
    }
  }

  // Get booking by QR code
  Future<Map<String, dynamic>?> getBookingByQRCode(String qrData) async {
    try {
      final query = await _firestore
          .collection('driver_bookings')
          .where('qrCode', isEqualTo: qrData)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        return doc.data();
      }
      return null;
    } catch (e) {
      print('Error getting booking by QR code: $e');
      return null;
    }
  }
}