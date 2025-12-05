// services/wallet_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class WalletService with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  double? _balance;
  bool _isLoading = false;
  String? _walletId;

  double? get balance => _balance;
  bool get isLoading => _isLoading;
  String? get walletId => _walletId;

  // Generate unique wallet ID for driver
  String _generateWalletId(String userId) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = userId.substring(0, 8);
    return 'wallet_${userId}_${timestamp}_$random';
  }

  // Get or create wallet with unique wallet ID
  Future<double> getWalletBalance() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('❌ No user logged in');
        _balance = 0.0;
        notifyListeners();
        return 0.0;
      }

      final doc =
          await _firestore.collection('driver_wallets').doc(user.uid).get();

      if (doc.exists) {
        final walletData = doc.data();
        final balanceValue = walletData?['balance'];
        final walletIdValue = walletData?['walletId'];

        if (balanceValue != null) {
          _balance = balanceValue.toDouble();
        } else {
          _balance = 0.0;
        }

        _walletId = walletIdValue ?? _generateWalletId(user.uid);

        print('💰 Wallet balance loaded: LKR $_balance');
        print('🆔 Wallet ID: $_walletId');
        notifyListeners();
        return _balance ?? 0.0;
      } else {
        await _initializeNewWallet(user.uid);
        _balance = 0.0;
        notifyListeners();
        return 0.0;
      }
    } catch (e) {
      print('❌ Error getting wallet balance: $e');
      _balance = 0.0;
      notifyListeners();
      return 0.0;
    }
  }

  // Initialize new wallet with unique wallet ID
  Future<void> _initializeNewWallet(String userId) async {
    try {
      final newWalletId = _generateWalletId(userId);

      await _firestore.collection('driver_wallets').doc(userId).set({
        'walletId': newWalletId,
        'balance': 0.0,
        'currency': 'LKR',
        'driverId': userId,
        'createdAt': FieldValue.serverTimestamp(),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      _balance = 0.0;
      _walletId = newWalletId;
      notifyListeners();
      print('✅ New wallet initialized for user: $userId');
      print('🆔 Wallet ID: $newWalletId');
    } catch (e) {
      print('❌ Error initializing new wallet: $e');
    }
  }

  // Get wallet by wallet ID (for external access)
  Future<Map<String, dynamic>?> getWalletByWalletId(String walletId) async {
    try {
      final query = await _firestore
          .collection('driver_wallets')
          .where('walletId', isEqualTo: walletId)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        final data = doc.data();
        return {
          'walletId': data['walletId'],
          'balance': data['balance'],
          'driverId': data['driverId'],
          'currency': data['currency'],
        };
      }
      return null;
    } catch (e) {
      print('❌ Error getting wallet by wallet ID: $e');
      return null;
    }
  }

  // Add money directly to wallet (for hold returns)
  Future<bool> addMoneyToWalletDirect(double amount, String description) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      final currentBalance = await getWalletBalance();
      final newBalance = currentBalance + amount;

      print('💵 Adding money to wallet directly:');
      print('   Current: LKR $currentBalance');
      print('   Adding: LKR $amount');
      print('   New Balance: LKR $newBalance');
      print('   Description: $description');
      print('   Wallet ID: $_walletId');

      await _firestore.collection('driver_wallets').doc(user.uid).update({
        'balance': newBalance,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('wallet_transactions').add({
        'driverId': user.uid,
        'walletId': _walletId,
        'type': 'credit',
        'amount': amount,
        'previousBalance': currentBalance,
        'newBalance': newBalance,
        'description': description,
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      _balance = newBalance;
      notifyListeners();

      print('✅ Money added successfully to wallet: $_walletId');
      return true;
    } catch (e) {
      print('❌ Error adding money to wallet: $e');
      return false;
    }
  }

  // Process hold return to driver's wallet
  Future<bool> processHoldReturn(String bookingId, double holdAmount) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      print('🔄 Processing hold return:');
      print('   Booking ID: $bookingId');
      print('   Hold Amount: LKR $holdAmount');
      print('   Wallet ID: $_walletId');

      final success = await addMoneyToWalletDirect(
          holdAmount, 'Hold amount returned for booking $bookingId');

      if (success) {
        await _updateHoldTransactionStatus(bookingId, 'returned');
        print('✅ Hold return processed successfully');
        return true;
      } else {
        throw Exception('Failed to add money to wallet');
      }
    } catch (e) {
      print('❌ Error processing hold return: $e');
      return false;
    }
  }

  // Update hold transaction status
  Future<void> _updateHoldTransactionStatus(
      String bookingId, String status) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final holdTransactions = await _firestore
          .collection('wallet_transactions')
          .where('driverId', isEqualTo: user.uid)
          .where('bookingId', isEqualTo: bookingId)
          .where('type', isEqualTo: 'hold')
          .where('status', isEqualTo: 'active')
          .get();

      for (final doc in holdTransactions.docs) {
        await doc.reference.update({
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
          'returnedAt': FieldValue.serverTimestamp(),
        });
      }

      print('✅ Hold transactions updated to: $status');
    } catch (e) {
      print('❌ Error updating hold transactions: $e');
    }
  }

  // Get available balance (total balance - active holds)
  Future<double> getAvailableBalance() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('❌ No user logged in');
        return 0.0;
      }

      final currentBalance = await getWalletBalance();
      print('💰 Current wallet balance: LKR $currentBalance');
      print('🆔 Wallet ID: $_walletId');

      double totalHolds = 0.0;

      try {
        print('🔍 Querying active holds...');

        final holdQuery = _firestore
            .collection('wallet_transactions')
            .where('driverId', isEqualTo: user.uid)
            .where('type', isEqualTo: 'hold')
            .where('status', isEqualTo: 'active');

        final holdSnapshot = await holdQuery.get();

        print(
            '✅ Hold query successful - Found ${holdSnapshot.docs.length} active holds');

        for (final doc in holdSnapshot.docs) {
          final data = doc.data();
          final amountValue = data['amount'];
          if (amountValue != null) {
            final amount = amountValue.toDouble();
            totalHolds += amount;
            final description = data['description'] ?? 'No description';
            print('   📋 Active hold: LKR $amount - $description');
          } else {
            print('   ⚠️ Hold amount is null, skipping');
          }
        }
      } catch (e) {
        print('❌ Error querying holds: $e');
        totalHolds = 0.0;
      }

      final availableBalance = currentBalance - totalHolds;

      print('💳 FINAL CALCULATION:');
      print('   Total Balance: LKR $currentBalance');
      print('   Active Holds: LKR $totalHolds');
      print('   Available Balance: LKR $availableBalance');
      print('   Wallet ID: $_walletId');

      return availableBalance > 0 ? availableBalance : 0.0;
    } catch (e) {
      print('❌ Critical error in getAvailableBalance: $e');
      return _balance ?? 0.0;
    }
  }

  // Place hold amount for booking
  Future<bool> placeHold(
      double amount, String bookingId, String description) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      final availableBalance = await getAvailableBalance();
      print('💳 Attempting to place hold:');
      print('   Amount: LKR $amount');
      print('   Available: LKR $availableBalance');
      print('   Booking ID: $bookingId');
      print('   Wallet ID: $_walletId');

      if (availableBalance < amount) {
        throw Exception(
            'Insufficient available balance. Available: LKR ${availableBalance.toStringAsFixed(2)}, Required: LKR ${amount.toStringAsFixed(2)}');
      }

      final transactionData = {
        'driverId': user.uid,
        'walletId': _walletId,
        'bookingId': bookingId,
        'type': 'hold',
        'amount': amount,
        'description': description,
        'status': 'active',
        'holdExpiry': DateTime.now().add(Duration(hours: 24)),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore
          .collection('wallet_transactions')
          .add(transactionData);

      print('✅ Hold placed successfully:');
      print('   Transaction ID: ${docRef.id}');
      print('   Amount: LKR $amount');
      print('   Booking: $bookingId');
      print('   Wallet: $_walletId');

      await getAvailableBalance();

      return true;
    } catch (e) {
      print('❌ Error placing hold: $e');
      throw Exception('Failed to place hold: $e');
    }
  }

  // Check if user can place hold
  Future<bool> canPlaceHold(double amount) async {
    try {
      final availableBalance = await getAvailableBalance();
      final canHold = availableBalance >= amount;
      print(
          '🔍 Can place hold LKR $amount? $canHold (Available: LKR $availableBalance)');
      print('🆔 Wallet ID: $_walletId');
      return canHold;
    } catch (e) {
      print('❌ Error checking hold capability: $e');
      return false;
    }
  }

  // Add money to wallet (top-up)
  Future<bool> addMoneyToWallet(double amount, String paymentMethod) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      _isLoading = true;
      notifyListeners();

      final currentBalance = await getWalletBalance();
      final newBalance = currentBalance + amount;

      print('💵 Adding money to wallet:');
      print('   Current: LKR $currentBalance');
      print('   Adding: LKR $amount');
      print('   New Balance: LKR $newBalance');
      print('   Wallet ID: $_walletId');

      await _firestore.collection('driver_wallets').doc(user.uid).update({
        'balance': newBalance,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('wallet_transactions').add({
        'driverId': user.uid,
        'walletId': _walletId,
        'type': 'deposit',
        'amount': amount,
        'previousBalance': currentBalance,
        'newBalance': newBalance,
        'paymentMethod': paymentMethod,
        'description': 'Wallet top-up',
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      _balance = newBalance;
      _isLoading = false;
      notifyListeners();

      print('✅ Money added successfully');
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('❌ Error adding money to wallet: $e');
      return false;
    }
  }

  // Get transaction history
  Stream<List<Map<String, dynamic>>> getTransactionHistory() {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    // PERFORMANCE: Limit to latest 50 transactions
    return _firestore
        .collection('wallet_transactions')
        .where('driverId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList());
  }

  // Get active holds
  Stream<List<Map<String, dynamic>>> getActiveHolds() {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    return _firestore
        .collection('wallet_transactions')
        .where('driverId', isEqualTo: user.uid)
        .where('type', isEqualTo: 'hold')
        .where('status', isEqualTo: 'active')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList());
  }

  // Get total active holds amount
  Future<double> getTotalActiveHolds() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 0.0;

      final holdTransactions = await _firestore
          .collection('wallet_transactions')
          .where('driverId', isEqualTo: user.uid)
          .where('type', isEqualTo: 'hold')
          .where('status', isEqualTo: 'active')
          .get();

      double totalHolds = 0.0;
      for (final doc in holdTransactions.docs) {
        final amountValue = doc.data()['amount'];
        if (amountValue != null) {
          totalHolds += amountValue.toDouble();
        }
      }

      return totalHolds;
    } catch (e) {
      print('❌ Error getting total active holds: $e');
      return 0.0;
    }
  }

  // Initialize wallet for new user
  Future<void> initializeWallet() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final doc =
          await _firestore.collection('driver_wallets').doc(user.uid).get();
      if (!doc.exists) {
        await _initializeNewWallet(user.uid);
      } else {
        print('✅ Existing wallet found for user: ${user.uid}');
        await getWalletBalance();
      }
    } catch (e) {
      print('❌ Error initializing wallet: $e');
    }
  }

  // Force refresh wallet data
  Future<void> forceRefresh() async {
    print('🔄 Force refreshing wallet data...');
    await getWalletBalance();
    await getAvailableBalance();
    notifyListeners();
  }

  // Enhanced debug function
  Future<void> debugWalletStatus() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('🔍 DEBUG: No user logged in');
        return;
      }

      print('\n🔍 === DEBUG WALLET STATUS ===');
      print('User ID: ${user.uid}');
      print('Wallet ID: $_walletId');

      // Check wallet document
      final walletDoc =
          await _firestore.collection('driver_wallets').doc(user.uid).get();
      print('✅ Wallet exists: ${walletDoc.exists}');
      if (walletDoc.exists) {
        final walletData = walletDoc.data()!;
        print('💰 Wallet Data:');
        print('   Balance: LKR ${walletData['balance']}');
        print('   Currency: ${walletData['currency']}');
        print('   Wallet ID: ${walletData['walletId']}');
        print('   Last Updated: ${walletData['lastUpdated']}');
      }

      // Check all transactions
      final allTransactions = await _firestore
          .collection('wallet_transactions')
          .where('driverId', isEqualTo: user.uid)
          .get();

      print('📊 Total transactions: ${allTransactions.docs.length}');

      // Check active holds specifically
      final activeHolds = await _firestore
          .collection('wallet_transactions')
          .where('driverId', isEqualTo: user.uid)
          .where('type', isEqualTo: 'hold')
          .where('status', isEqualTo: 'active')
          .get();

      print('📋 Active holds: ${activeHolds.docs.length}');
      double totalActiveHolds = 0.0;
      for (final doc in activeHolds.docs) {
        final data = doc.data();
        final amountValue = data['amount'];
        if (amountValue != null) {
          final amount = amountValue.toDouble();
          totalActiveHolds += amount;
          print(
              '   📍 Hold: LKR $amount - ${data['description']} (ID: ${doc.id})');
          print('   Wallet ID: ${data['walletId']}');
        }
      }
      print('   Total active holds amount: LKR $totalActiveHolds');

      // Calculate final available balance
      final currentBalance = walletDoc.exists
          ? (walletDoc.data()!['balance'] ?? 0.0).toDouble()
          : 0.0;
      final calculatedAvailable = currentBalance - totalActiveHolds;
      print('🎯 FINAL CALCULATION:');
      print('   Total Balance: LKR $currentBalance');
      print('   Active Holds: LKR $totalActiveHolds');
      print('   Available Balance: LKR $calculatedAvailable');
      print('   Wallet ID: $_walletId');
      print('=== END DEBUG ===\n');
    } catch (e) {
      print('❌ Debug error: $e');
    }
  }
}
