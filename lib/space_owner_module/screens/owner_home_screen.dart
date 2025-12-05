import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import '../widgets/notification_bell_icon.dart';
import '../widgets/simple_stats_card.dart';
import '../widgets/my_bookings_3d_card.dart';
import '../widgets/sales_card.dart';
import '../widgets/performance_analytics_card.dart';
import '../widgets/monthly_revenue_chart.dart';
import '../widgets/weekly_revenue_chart.dart';
import '../widgets/category_pie_chart.dart';
import '../services/space_owner_auth_service.dart';
import '../models/space_owner.dart';
import '../../models/district_pricing.dart';
import '../../services/tts_service.dart';
import '../providers/voice_announcement_provider.dart';
import 'kyc/kyc_step_one_screen.dart';
import 'notifications_screen.dart';
import 'my_bookings_screen.dart';
import 'chat_list_screen.dart';
import 'order_history_screen.dart';
import 'weekly_revenue_screen.dart';
import 'edit_profile_screen.dart';
import 'payment_methods_screen.dart';
import 'notification_settings_screen.dart';
import 'settings_screen.dart';
import 'admin_chat_screen.dart';
import 'qr_scanner_screen.dart';

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Consumer<SpaceOwnerAuthService>(
      builder: (context, authService, _) {
        final owner = authService.currentOwner;
        final isKycCompleted = owner?.kycStatus == KYCStatus.approved;
        final showKycBanner = !isKycCompleted;

        final screens = [
          HomePage(
            showKycBanner: showKycBanner,
            onTabChange: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
          const RevenuePage(),
          const MySpacePage(),
          const ProfilePage(),
        ];

        return Scaffold(
          body: screens[_currentIndex],
          bottomNavigationBar: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF11998E),
                  Color(0xFF38EF7D),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF11998E).withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                type: BottomNavigationBarType.fixed,
                backgroundColor: Colors.transparent,
                selectedItemColor: Colors.white,
                unselectedItemColor: Colors.white70,
                elevation: 0,
                showSelectedLabels: true,
                showUnselectedLabels: true,
                selectedFontSize: 12,
                unselectedFontSize: 12,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home_rounded),
                    label: 'Home',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.account_balance_wallet_rounded),
                    label: 'Revenue',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.local_parking_rounded),
                    label: 'My Space',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.person_rounded),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Home Page
class HomePage extends StatefulWidget {
  final bool showKycBanner;
  final Function(int)? onTabChange;

  const HomePage({super.key, required this.showKycBanner, this.onTabChange});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _chatAnimationController;
  late AnimationController _qrAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  String? _kycStatus;
  String? _selectedDistrict;

  // Owner data from Firestore
  String? _ownerName;
  String? _ownerEmail;
  String? _ownerPhone;
  String? _ownerAddress;
  int _totalSpaces = 0;
  int _availableSpaces = 0;
  int _activeBookings = 0;
  int _acceptedBookings = 0;
  int _totalBookings = 0;
  int _pendingBookingsCount = 0;
  int _previousPendingBookingsCount =
      0; // Track previous count for voice announcement
  bool _showApprovalNotification = false;
  final TtsService _ttsService = TtsService(); // TTS service instance

  // Add stream subscription for real-time KYC status updates
  void _listenToKycStatus() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      print('⚠️ HomePage: No current user for KYC status listener');
      return;
    }

    print(
        '🔍 HomePage: Setting up KYC status listener for user: ${currentUser.uid}');

    // Listen to space_owners FIRST (approved users)
    FirebaseFirestore.instance
        .collection('space_owners')
        .doc(currentUser.uid)
        .snapshots()
        .listen((approvedSnapshot) {
      if (mounted) {
        if (approvedSnapshot.exists) {
          // User is in space_owners (approved) - load data from here
          final data = approvedSnapshot.data();
          final currentKycStatus = data?['kycStatus'] ?? 'approved';
          final wasApprovedBefore = _kycStatus == 'approved';

          // Extract slot data
          final kycData = data?['kycData'];
          int bikeSlots = 0,
              carSlots = 0,
              busSlots = 0,
              threeWheelSlots = 0,
              lorrySlots = 0;

          // Read from slotSummary (inside kycData or root)
          Map<String, dynamic>? slotSummary;
          if (data?['slotSummary'] != null && data?['slotSummary'] is Map) {
            slotSummary = Map<String, dynamic>.from(data!['slotSummary']);
          } else if (kycData != null &&
              kycData is Map &&
              kycData['slotSummary'] != null) {
            slotSummary = Map<String, dynamic>.from(kycData['slotSummary']);
          }

          if (slotSummary != null) {
            bikeSlots = (slotSummary['bikeSlots'] ?? 0) as int;
            carSlots = (slotSummary['carSlots'] ?? 0) as int;
            busSlots = (slotSummary['busSlots'] ?? 0) as int;
            threeWheelSlots = (slotSummary['threeWheelSlots'] ?? 0) as int;
            lorrySlots = (slotSummary['lorrySlots'] ?? 0) as int;
          }

          final total =
              bikeSlots + carSlots + busSlots + threeWheelSlots + lorrySlots;

          setState(() {
            _kycStatus = currentKycStatus;
            _ownerName = data?['fullName'];
            _ownerEmail = data?['email'];
            _ownerPhone = data?['phoneNumber'];
            _ownerAddress = data?['address'];
            _totalSpaces = total;
            _selectedDistrict = data?['selectedDistrict'];
          });

          print(
              '✅ HomePage: Loaded from space_owners - Name: $_ownerName, Total Slots: $total');
          _loadAvailableSpaces(currentUser.uid);

          // Show notification if just approved
          if (!wasApprovedBefore && currentKycStatus == 'approved') {
            setState(() {
              _showApprovalNotification = true;
            });
            Future.delayed(const Duration(minutes: 1), () {
              if (mounted) {
                setState(() {
                  _showApprovalNotification = false;
                });
              }
            });
          }
        } else {
          // NOT in space_owners - check pending_owners instead
          FirebaseFirestore.instance
              .collection('pending_owners')
              .doc(currentUser.uid)
              .get()
              .then((pendingSnapshot) async {
            if (!mounted) return;

            if (pendingSnapshot.exists) {
              // User is in pending_owners - load and handle data
              final data = pendingSnapshot.data();
              final currentStatus = data?['kycStatus'];

              // Extract slot data
              final kycData = data?['kycData'];
              int bikeSlots = 0,
                  carSlots = 0,
                  busSlots = 0,
                  threeWheelSlots = 0,
                  lorrySlots = 0;

              // Read from slotSummary (inside kycData or root)
              Map<String, dynamic>? slotSummary;
              if (data?['slotSummary'] != null && data?['slotSummary'] is Map) {
                slotSummary = Map<String, dynamic>.from(data!['slotSummary']);
              } else if (kycData != null &&
                  kycData is Map &&
                  kycData['slotSummary'] != null) {
                slotSummary = Map<String, dynamic>.from(kycData['slotSummary']);
              }

              if (slotSummary != null) {
                bikeSlots = (slotSummary['bikeSlots'] ?? 0) as int;
                carSlots = (slotSummary['carSlots'] ?? 0) as int;
                busSlots = (slotSummary['busSlots'] ?? 0) as int;
                threeWheelSlots = (slotSummary['threeWheelSlots'] ?? 0) as int;
                lorrySlots = (slotSummary['lorrySlots'] ?? 0) as int;
              }

              final total = bikeSlots +
                  carSlots +
                  busSlots +
                  threeWheelSlots +
                  lorrySlots;

              setState(() {
                _kycStatus = currentStatus;
                _ownerName = data?['fullName'];
                _ownerEmail = data?['email'];
                _ownerPhone = data?['phoneNumber'];
                _ownerAddress = data?['address'];
                _totalSpaces = total;
                _selectedDistrict = data?['selectedDistrict'];
                // KYC data available in pending_owners
              });

              print(
                  '✅ HomePage: Loaded from pending_owners - Name: $_ownerName, Status: $currentStatus, Slots: $total');
              _loadAvailableSpaces(currentUser.uid);

              // If approved in pending_owners, the migration will be handled by the separate listener below
            } else {
              // Not found in either collection
              print(
                  '⚠️ HomePage: User not found in space_owners or pending_owners');
            }
          });
        }
      }
    });

    // Separate listener ONLY for pending_owners to handle real-time migration when approved
    FirebaseFirestore.instance
        .collection('pending_owners')
        .doc(currentUser.uid)
        .snapshots()
        .listen((pendingSnapshot) async {
      if (mounted) {
        // Only process if user exists in pending_owners AND is approved for migration
        if (pendingSnapshot.exists) {
          final data = pendingSnapshot.data();
          final currentStatus = data?['kycStatus'];

          // Check if already migrated to prevent repeated migrations
          final spaceOwnerDoc = await FirebaseFirestore.instance
              .collection('space_owners')
              .doc(currentUser.uid)
              .get();

          final alreadyMigrated = spaceOwnerDoc.exists &&
              spaceOwnerDoc.data()?['movedFromPending'] == true;

          // ONLY trigger migration if approved AND not yet migrated
          if (currentStatus == 'approved' && data != null && !alreadyMigrated) {
            print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
            print('🎉 ADMIN APPROVED! MIGRATING ALL DATA TO SPACE_OWNERS');
            print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
            print('📊 Source Data Available in pending_owners:');
            print(
                '   - Basic Info: ${data['fullName']}, ${data['email']}, ${data['phoneNumber']}');
            print(
                '   - kycStep1Data exists: ${data.containsKey('kycStep1Data')}');
            print(
                '   - kycStep2Data exists: ${data.containsKey('kycStep2Data')}');
            print(
                '   - kycStep3Data exists: ${data.containsKey('kycStep3Data')}');
            print(
                '   - kycStep4Data exists: ${data.containsKey('kycStep4Data')}');
            print(
                '   - kycStep5Data exists: ${data.containsKey('kycStep5Data')}');
            print(
                '   - Slots: bike=${data['bikeSlots']}, car=${data['carSlots']}, bus=${data['busSlots']}');
            print(
                '   - vehicleCategories exists: ${data.containsKey('vehicleCategories')}');
            print(
                '   - spaceDetails exists: ${data.containsKey('spaceDetails')}');
            print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

            // Automatically move data from pending_owners to space_owners
            try {
              print('🔄 Starting COMPLETE data migration...');
              print('📊 Source data has ${data.keys.length} fields');

              // ========================================
              // COMPLETE 1:1 COPY - EXACT AS PENDING_OWNERS
              // No modifications, just copy everything as-is
              // ========================================
              final completeData = <String, dynamic>{};

              // ========================================
              // 1. BASIC USER INFO (REQUIRED FIELDS)
              // ========================================
              completeData['uid'] = currentUser.uid;
              completeData['email'] = data['email'] ?? '';
              completeData['fullName'] = data['fullName'] ?? '';
              completeData['phoneNumber'] = data['phoneNumber'] ?? '';
              completeData['address'] = data['address'] ?? '';

              // Optional profile image
              if (data.containsKey('profileImageUrl') &&
                  data['profileImageUrl'] != null) {
                completeData['profileImageUrl'] = data['profileImageUrl'];
              }

              // Timestamps
              completeData['createdAt'] =
                  data['createdAt'] ?? FieldValue.serverTimestamp();
              completeData['registeredAt'] = data['registeredAt'] ??
                  data['createdAt'] ??
                  FieldValue.serverTimestamp();
              completeData['updatedAt'] = FieldValue.serverTimestamp();

              print(
                  '✅ Copied: Basic user info (uid, email, fullName, phoneNumber, address)');

              // ========================================
              // 2. BANK DETAILS (Array)
              // ========================================
              if (data['bankDetails'] != null && data['bankDetails'] is List) {
                completeData['bankDetails'] = List.from(data['bankDetails']);
                print(
                    '✅ Copied: bankDetails array with ${completeData['bankDetails'].length} accounts');
              }

              // ========================================
              // 3. KYC STATUS & APPROVAL
              // ========================================
              completeData['kycStatus'] = 'approved';
              completeData['approvedAt'] = FieldValue.serverTimestamp();
              completeData['movedFromPending'] = true;

              print('✅ Updated: kycStatus → approved');

              // ========================================
              // 4. KYC DETAILS (Complete Object with URLs)
              // ========================================
              if (data['kycDetails'] != null && data['kycDetails'] is Map) {
                completeData['kycDetails'] =
                    Map<String, dynamic>.from(data['kycDetails']);
                print(
                    '✅ Copied: kycDetails with fields: ${completeData['kycDetails'].keys.toList()}');
              }

              // ========================================
              // 5. SPACE DETAILS (Complete Object - CRITICAL!)
              // ========================================
              if (data['spaceDetails'] != null && data['spaceDetails'] is Map) {
                final spaceDetails =
                    Map<String, dynamic>.from(data['spaceDetails']);

                // Deep copy nested objects
                if (spaceDetails['location'] != null &&
                    spaceDetails['location'] is Map) {
                  spaceDetails['location'] =
                      Map<String, dynamic>.from(spaceDetails['location']);
                }

                if (spaceDetails['dimensions'] != null &&
                    spaceDetails['dimensions'] is Map) {
                  spaceDetails['dimensions'] =
                      Map<String, dynamic>.from(spaceDetails['dimensions']);
                }

                if (spaceDetails['spaceImages'] != null &&
                    spaceDetails['spaceImages'] is List) {
                  spaceDetails['spaceImages'] =
                      List.from(spaceDetails['spaceImages']);
                }

                if (spaceDetails['allowedVehicleTypes'] != null &&
                    spaceDetails['allowedVehicleTypes'] is List) {
                  spaceDetails['allowedVehicleTypes'] =
                      List.from(spaceDetails['allowedVehicleTypes']);
                }

                completeData['spaceDetails'] = spaceDetails;

                print('✅ Copied: spaceDetails with:');
                print('   🏍️  bikeCount: ${spaceDetails['bikeCount']}');
                print('   🚗 carCount: ${spaceDetails['carCount']}');
                print('   🚌 busCount: ${spaceDetails['busCount'] ?? 0}');
                print(
                    '   🛺 threeWheelCount: ${spaceDetails['threeWheelCount'] ?? 0}');
                print('   📦 totalSlots: ${spaceDetails['totalSlots']}');
                print('   📍 location: ${spaceDetails['location']}');
                print('   📏 dimensions: ${spaceDetails['dimensions']}');
                print(
                    '   🖼️  spaceImages: ${spaceDetails['spaceImages']?.length ?? 0} images');
              }

              // ========================================
              // 6. KYC STEP DATA (ALL STEPS 1-5)
              // Copy ALL KYC step data to preserve complete submission
              // ========================================

              // KYC Step 1: Live Photo
              if (data['kycStep1Data'] != null && data['kycStep1Data'] is Map) {
                completeData['kycStep1Data'] =
                    Map<String, dynamic>.from(data['kycStep1Data']);
                print('✅ Copied: kycStep1Data (Live Photo)');
              }

              // KYC Step 2: Address/Location
              if (data['kycStep2Data'] != null && data['kycStep2Data'] is Map) {
                completeData['kycStep2Data'] =
                    Map<String, dynamic>.from(data['kycStep2Data']);
                print('✅ Copied: kycStep2Data (Address/Location)');
              }

              // KYC Step 3: NIC/Documents
              if (data['kycStep3Data'] != null && data['kycStep3Data'] is Map) {
                completeData['kycStep3Data'] =
                    Map<String, dynamic>.from(data['kycStep3Data']);
                print('✅ Copied: kycStep3Data (NIC/Documents)');
              }

              // KYC Step 4: Verification Photo
              if (data['kycStep4Data'] != null && data['kycStep4Data'] is Map) {
                completeData['kycStep4Data'] =
                    Map<String, dynamic>.from(data['kycStep4Data']);
                print('✅ Copied: kycStep4Data (Verification Photo)');
              }

              // KYC Step 5: Vehicle Slots & Space Details
              if (data['kycStep5Data'] != null && data['kycStep5Data'] is Map) {
                completeData['kycStep5Data'] =
                    Map<String, dynamic>.from(data['kycStep5Data']);
                print('✅ Copied: kycStep5Data (Vehicle Slots & Space Info)');
              }

              // Legacy kycData object (if exists) - with deep copy of nested arrays
              if (data['kycData'] != null && data['kycData'] is Map) {
                final kycData = Map<String, dynamic>.from(data['kycData']);

                // Deep copy additionalSpaceImages array if exists
                if (kycData['additionalSpaceImages'] != null &&
                    kycData['additionalSpaceImages'] is List) {
                  kycData['additionalSpaceImages'] =
                      List.from(kycData['additionalSpaceImages']);
                  print(
                      '   📸 additionalSpaceImages: ${kycData['additionalSpaceImages'].length} images');
                }

                completeData['kycData'] = kycData;
                print('✅ Copied: kycData (legacy structure with nested data)');
              }

              // Additional Space Images at root level (if exists)
              if (data['additionalSpaceImages'] != null &&
                  data['additionalSpaceImages'] is List) {
                completeData['additionalSpaceImages'] =
                    List.from(data['additionalSpaceImages']);
                print(
                    '✅ Copied: additionalSpaceImages (${completeData['additionalSpaceImages'].length} images at root)');
              }

              // ========================================
              // 7. SLOT DATA & VEHICLE CATEGORIES
              // Copy all slot-related data for parking management
              // ========================================

              // Root level slot counts
              if (data.containsKey('bikeSlots')) {
                completeData['bikeSlots'] = data['bikeSlots'] ?? 0;
              }
              if (data.containsKey('carSlots')) {
                completeData['carSlots'] = data['carSlots'] ?? 0;
              }
              if (data.containsKey('busSlots')) {
                completeData['busSlots'] = data['busSlots'] ?? 0;
              }
              if (data.containsKey('threeWheelSlots')) {
                completeData['threeWheelSlots'] = data['threeWheelSlots'] ?? 0;
              }
              if (data.containsKey('lorrySlots')) {
                completeData['lorrySlots'] = data['lorrySlots'] ?? 0;
              }

              print(
                  '✅ Copied: Slot counts (bike: ${completeData['bikeSlots']}, car: ${completeData['carSlots']}, bus: ${completeData['busSlots']}, threeWheel: ${completeData['threeWheelSlots']}, lorry: ${completeData['lorrySlots']})');

              // Slot summary object
              if (data['slotSummary'] != null && data['slotSummary'] is Map) {
                completeData['slotSummary'] =
                    Map<String, dynamic>.from(data['slotSummary']);
                print('✅ Copied: slotSummary');
              }

              // Allowed vehicle types list
              if (data['allowedVehicleTypes'] != null &&
                  data['allowedVehicleTypes'] is List) {
                completeData['allowedVehicleTypes'] =
                    List.from(data['allowedVehicleTypes']);
                print(
                    '✅ Copied: allowedVehicleTypes (${completeData['allowedVehicleTypes'].length} types)');
              }

              // Vehicle categories with slot IDs (COMPLETE DEEP COPY)
              if (data['vehicleCategories'] != null &&
                  data['vehicleCategories'] is Map) {
                final vehicleCategories = <String, dynamic>{};
                final originalCategories =
                    data['vehicleCategories'] as Map<String, dynamic>;

                // Deep copy each category with ALL nested data
                originalCategories.forEach((key, value) {
                  if (value is Map) {
                    final categoryData = Map<String, dynamic>.from(value);

                    // Deep copy slotIds array
                    if (categoryData['slotIds'] != null &&
                        categoryData['slotIds'] is List) {
                      categoryData['slotIds'] =
                          List.from(categoryData['slotIds']);
                      print(
                          '   📋 $key: ${categoryData['slotIds'].length} slot IDs');
                    }

                    vehicleCategories[key] = categoryData;
                  }
                });

                completeData['vehicleCategories'] = vehicleCategories;
                print(
                    '✅ Copied: vehicleCategories with slot IDs (${vehicleCategories.keys.length} categories)');
                print('   Categories: ${vehicleCategories.keys.toList()}');
              }

              // Vehicle Slot Details (if exists separately)
              if (data['vehicleSlotDetails'] != null &&
                  data['vehicleSlotDetails'] is Map) {
                final vehicleSlotDetails = <String, dynamic>{};
                final originalSlotDetails =
                    data['vehicleSlotDetails'] as Map<String, dynamic>;

                // Deep copy vehicle slot details
                originalSlotDetails.forEach((key, value) {
                  if (value is Map) {
                    vehicleSlotDetails[key] = Map<String, dynamic>.from(value);
                  } else if (value is List) {
                    vehicleSlotDetails[key] = List.from(value);
                  } else {
                    vehicleSlotDetails[key] = value;
                  }
                });

                completeData['vehicleSlotDetails'] = vehicleSlotDetails;
                print(
                    '✅ Copied: vehicleSlotDetails (${vehicleSlotDetails.keys.length} entries)');
              }

              // ========================================
              // 8. DEEP COPY ALL REMAINING FIELDS
              // Recursive deep copy to preserve exact structure
              // ========================================

              // Helper function for deep copy
              dynamic deepCopy(dynamic value) {
                if (value is Map) {
                  final map = <String, dynamic>{};
                  value.forEach((k, v) {
                    map[k] = deepCopy(v);
                  });
                  return map;
                } else if (value is List) {
                  return value.map((item) => deepCopy(item)).toList();
                } else {
                  return value;
                }
              }

              // Copy ALL remaining fields with deep copy
              data.forEach((key, value) {
                if (!completeData.containsKey(key)) {
                  completeData[key] = deepCopy(value);
                  print(
                      '📋 Deep copied field: $key (Type: ${value.runtimeType})');
                }
              });

              print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
              print('✅ COMPLETE DATA PREPARED FOR MIGRATION');
              print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
              print('📊 Source (pending_owners): ${data.keys.length} fields');
              print(
                  '📦 Destination (space_owners): ${completeData.keys.length} fields');
              print(
                  '✅ Match: ${data.keys.length == completeData.keys.length ? 'PERFECT ✓' : 'MISMATCH ✗'}');
              print('');
              print('📋 All Fields: ${completeData.keys.toList()}');
              print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

              // Print detailed summary of what's being copied
              print('');
              print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
              print('📋 COMPLETE DATA MIGRATION SUMMARY:');
              print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
              print('✅ Basic Info: uid, email, fullName, phoneNumber, address');
              print('');
              print('📸 KYC Steps:');
              print(
                  '   Step 1 (Live Photo): ${completeData.containsKey('kycStep1Data') ? '✅' : '❌'}');
              print(
                  '   Step 2 (Address): ${completeData.containsKey('kycStep2Data') ? '✅' : '❌'}');
              print(
                  '   Step 3 (Documents): ${completeData.containsKey('kycStep3Data') ? '✅' : '❌'}');
              print(
                  '   Step 4 (Verification): ${completeData.containsKey('kycStep4Data') ? '✅' : '❌'}');
              print(
                  '   Step 5 (Slots): ${completeData.containsKey('kycStep5Data') ? '✅' : '❌'}');
              print(
                  '   Legacy kycData: ${completeData.containsKey('kycData') ? '✅' : '❌'}');
              print('');
              print('🚗 Vehicle & Slot Data:');
              print(
                  '   Slot Counts: bike=${completeData['bikeSlots'] ?? 0}, car=${completeData['carSlots'] ?? 0}, bus=${completeData['busSlots'] ?? 0}');
              print(
                  '   Three Wheel: ${completeData['threeWheelSlots'] ?? 0}, Lorry: ${completeData['lorrySlots'] ?? 0}');
              print(
                  '   Slot Summary: ${completeData.containsKey('slotSummary') ? '✅' : '❌'}');
              print(
                  '   Allowed Types: ${completeData.containsKey('allowedVehicleTypes') ? '✅ (${(completeData['allowedVehicleTypes'] as List).length})' : '❌'}');
              print(
                  '   Vehicle Categories: ${completeData.containsKey('vehicleCategories') ? '✅' : '❌'}');
              print(
                  '   Vehicle Slot Details: ${completeData.containsKey('vehicleSlotDetails') ? '✅' : '❌'}');
              print('');
              print('📍 Other Data:');
              print(
                  '   Space Details: ${completeData.containsKey('spaceDetails') ? '✅' : '❌'}');
              print(
                  '   Bank Details: ${completeData.containsKey('bankDetails') ? '✅' : '❌'}');
              print(
                  '   KYC Details: ${completeData.containsKey('kycDetails') ? '✅' : '❌'}');
              print(
                  '   Additional Images: ${completeData.containsKey('additionalSpaceImages') ? '✅ (${(completeData['additionalSpaceImages'] as List).length})' : '❌'}');
              print('');
              print(
                  '📦 Total Fields Being Migrated: ${completeData.keys.length}');
              print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
              print('');

              // Copy ALL data to space_owners (complete overwrite)
              print('🔄 Writing data to space_owners collection...');
              await FirebaseFirestore.instance
                  .collection('space_owners')
                  .doc(currentUser.uid)
                  .set(completeData, SetOptions(merge: false));

              print('✅ Data written to space_owners successfully!');

              // NOTE: Keep pending_owners as backup - DO NOT DELETE
              // This preserves original data for troubleshooting and recovery
              // await FirebaseFirestore.instance
              //     .collection('pending_owners')
              //     .doc(currentUser.uid)
              //     .delete();

              print(
                  '✅ Data migrated to space_owners (pending_owners kept as backup)');

              // Create notification
              await FirebaseFirestore.instance.collection('notifications').add({
                'userId': currentUser.uid,
                'type': 'kyc_approved',
                'title': 'KYC Approved! 🎉',
                'message':
                    'Your account has been verified by admin. You can now add parking spaces.',
                'createdAt': FieldValue.serverTimestamp(),
                'read': false,
                'autoDeleteAt': Timestamp.fromDate(
                  DateTime.now().add(const Duration(minutes: 1)),
                ),
              });

              print(
                  '✅ Data successfully moved to space_owners with all fields!');
            } catch (e) {
              print('❌ Error moving data: $e');
            }
          }
        } else {
          setState(() {
            _kycStatus = 'not_started';
          });
        }
      }
    });
  }

  // Load parking spaces data from space_owners or pending_owners collection
  void _loadParkingSpaces() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      print('⚠️ No current user for loading parking spaces');
      return;
    }

    // NOTE: Slot data loading is now handled by _listenToKycStatus()
    // This method only loads bookings and available spaces

    // Listen to pending bookings from driver_bookings for notifications
    FirebaseFirestore.instance
        .collection('driver_bookings')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((pendingSnapshot) {
      if (mounted) {
        // Filter bookings by matching slotId prefix with current user ID
        final userPendingBookings = pendingSnapshot.docs.where((doc) {
          final data = doc.data();
          final slotId = data['slotId'] as String?;
          if (slotId == null) return false;

          // Extract spaceowner from slotId format: {spaceowner}_{vehicleType}_{slotNumber}
          final parts = slotId.split('_');
          final spaceowner = parts.isNotEmpty ? parts.first : '';
          return spaceowner == currentUser.uid;
        }).toList();

        print(
            '🔔 [PENDING BOOKINGS] Total pending: ${pendingSnapshot.docs.length}');
        print(
            '🔔 [PENDING BOOKINGS] For this owner: ${userPendingBookings.length}');

        setState(() {
          // Check if new booking arrived
          if (userPendingBookings.length > _previousPendingBookingsCount &&
              _previousPendingBookingsCount >= 0) {
            // New booking notification - check if voice is enabled
            final voiceProvider =
                Provider.of<VoiceAnnouncementProvider>(context, listen: false);

            if (voiceProvider.isEnabled) {
              // Extract vehicle type from the latest booking
              String? vehicleType;
              if (userPendingBookings.isNotEmpty) {
                final latestBooking = userPendingBookings.first.data();
                vehicleType = latestBooking['vehicleType'] as String?;

                // Convert vehicle type to readable format
                if (vehicleType != null) {
                  switch (vehicleType.toLowerCase()) {
                    case 'bike':
                      vehicleType = 'bike';
                      break;
                    case 'car':
                      vehicleType = 'car';
                      break;
                    case 'bus':
                      vehicleType = 'bus';
                      break;
                    case 'threewheel':
                      vehicleType = 'three wheel';
                      break;
                    case 'lorry':
                      vehicleType = 'lorry';
                      break;
                  }
                }
              }

              final ownerName = _ownerName ?? 'Thenula';
              print(
                  '🔊 [TTS] New booking detected! Playing voice announcement for $ownerName (Vehicle: $vehicleType)');
              _ttsService.announceNewBooking(ownerName,
                  vehicleType: vehicleType);
            } else {
              print('🔇 [TTS] Voice announcements disabled in settings');
            }
          }

          _previousPendingBookingsCount =
              _pendingBookingsCount; // Save current as previous
          _pendingBookingsCount = userPendingBookings.length;
        });
      }
    }, onError: (error) {
      print('⚠️ [PENDING BOOKINGS] Permission error (ignoring): $error');
      if (mounted) {
        setState(() {
          _pendingBookingsCount = 0;
        });
      }
    });

    // Listen to bookings (both active and accepted)
    FirebaseFirestore.instance
        .collection('driver_bookings')
        .where('status', whereIn: ['active', 'accepted'])
        .snapshots()
        .listen((bookingsSnapshot) {
          if (mounted) {
            // Filter bookings by matching slotId prefix with current user ID
            final userBookings = bookingsSnapshot.docs.where((doc) {
              final data = doc.data();
              final slotId = data['slotId'] as String?;
              if (slotId == null) return false;

              final parts = slotId.split('_');
              final spaceowner = parts.isNotEmpty ? parts.first : '';
              return spaceowner == currentUser.uid;
            }).toList();

            // Count active (Now tab), accepted (Booking tab), and total
            final activeCount = userBookings.where((doc) {
              final data = doc.data();
              return data['status'] == 'active';
            }).length;

            final acceptedCount = userBookings.where((doc) {
              final data = doc.data();
              return data['status'] == 'accepted';
            }).length;

            final totalCount = activeCount + acceptedCount;

            print('📅 Active Bookings (Now tab): $activeCount');
            print('📅 Accepted Bookings (Booking tab): $acceptedCount');
            print('📅 Total Bookings: $totalCount');

            setState(() {
              _activeBookings = activeCount;
              _acceptedBookings = acceptedCount;
              _totalBookings = totalCount;
            });
          }
        }, onError: (error) {
          print('⚠️ [BOOKINGS] Permission error (ignoring): $error');
          if (mounted) {
            setState(() {
              _activeBookings = 0;
              _acceptedBookings = 0;
              _totalBookings = 0;
            });
          }
        });

    // Keep old bookings collection listener for backward compatibility
    FirebaseFirestore.instance
        .collection('bookings')
        .where('ownerId', isEqualTo: currentUser.uid)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .listen((bookingsSnapshot) {
      if (mounted) {
        final activeCount = bookingsSnapshot.docs.length;

        print('📅 Active Bookings: $activeCount');

        setState(() {
          _activeBookings = activeCount;
        });
      }
    });
  }

  // Helper method to load available spaces
  void _loadAvailableSpaces(String ownerId) {
    FirebaseFirestore.instance
        .collection('parking_spaces')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .listen((spacesSnapshot) {
      if (mounted) {
        final available = spacesSnapshot.docs
            .where((doc) => doc.data()['status'] == 'available')
            .length;

        print('   Available: $available');

        setState(() {
          _availableSpaces = available;
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _animationController.forward();

    // Initialize chat button animation
    _chatAnimationController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    )..repeat(reverse: true);

    // Initialize QR scanner animation
    _qrAnimationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _loadKycStatus();
    _listenToKycStatus(); // Start listening for real-time updates
    _loadParkingSpaces(); // Load parking spaces data
  }

  Future<void> _loadKycStatus() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser != null) {
      try {
        // First check if user is approved (in space_owners collection)
        final approvedDoc = await FirebaseFirestore.instance
            .collection('space_owners')
            .doc(currentUser.uid)
            .get();

        if (mounted && approvedDoc.exists) {
          // User is approved
          setState(() {
            _kycStatus = 'approved';
          });
          return;
        }

        // If not approved, check pending_owners collection
        final pendingDoc = await FirebaseFirestore.instance
            .collection('pending_owners')
            .doc(currentUser.uid)
            .get();

        if (mounted && pendingDoc.exists) {
          setState(() {
            _kycStatus = pendingDoc.data()?['kycStatus'];
          });
        } else if (mounted) {
          // No document found - user needs to complete registration/KYC
          setState(() {
            _kycStatus = 'not_started';
          });
        }
      } catch (e) {
        print('Error loading KYC status: $e');
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _chatAnimationController.dispose();
    _qrAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SpaceOwnerAuthService>(
      builder: (context, authService, child) {
        // Use data from SpaceOwnerAuthService - NO setState here!
        final owner = authService.currentOwner;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                // Build profile picture from Firestore listener data (no state)
                FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('pending_owners')
                      .doc(FirebaseAuth.instance.currentUser?.uid)
                      .get(),
                  builder: (context, snapshot) {
                    String? imgBase64;
                    if (snapshot.hasData && snapshot.data!.exists) {
                      final data =
                          snapshot.data!.data() as Map<String, dynamic>?;
                      imgBase64 = data?['kycData']?['livePhoto'] as String?;
                    }
                    return CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white,
                      backgroundImage: imgBase64 != null
                          ? MemoryImage(base64Decode(imgBase64))
                          : null,
                      child: imgBase64 == null
                          ? const Icon(
                              Icons.person,
                              size: 20,
                              color: Color(0xFF11998E),
                            )
                          : null,
                    );
                  },
                ),
                const SizedBox(width: 12),
                Text(
                  'Hi ${owner?.fullName ?? _ownerName ?? 'Space Owner'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF11998E),
            foregroundColor: Colors.white,
            elevation: 0,
            actions: [
              NotificationBellIcon(
                count: _pendingBookingsCount,
                type: _pendingBookingsCount > 0
                    ? NotificationType.newBooking
                    : NotificationType.none,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(width: 16),
            ],
          ),
          extendBodyBehindAppBar: true,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF11998E),
                  Color(0xFF38EF7D),
                ],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),

                    // Stats Cards - Overview Section
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: const Text(
                          'Overview',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Row(
                        children: [
                          Expanded(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: const Duration(milliseconds: 600),
                              builder: (context, value, child) {
                                return Transform.scale(
                                  scale: value,
                                  child: SimpleStatsCard(
                                    title: 'Total Spaces',
                                    value: '$_totalSpaces',
                                    icon: Icons.local_parking,
                                    color: const Color(0xFF38EF7D),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.0, end: 1.0),
                              duration: const Duration(milliseconds: 800),
                              builder: (context, value, child) {
                                return Transform.scale(
                                  scale: value,
                                  child: SimpleStatsCard(
                                    title: 'Available',
                                    value: '$_availableSpaces',
                                    icon: Icons.check_circle_outline,
                                    color: const Color(0xFFFFFFFF),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // My Bookings 3D Card - Full Width
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 1000),
                      builder: (context, value, child) {
                        return Transform.translate(
                          offset: Offset(0, 50 * (1 - value)),
                          child: Opacity(
                            opacity: value,
                            child: child,
                          ),
                        );
                      },
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MyBookingsScreen(),
                            ),
                          );
                        },
                        child: MyBookings3DCard(
                          activeCount: _activeBookings,
                          acceptedCount: _acceptedBookings,
                          totalCount: _totalBookings,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Notifications Section
                    const Text(
                      'Notifications',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // New Booking Alert Card - Modern Animated UI
                    if (_pendingBookingsCount > 0)
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NotificationsScreen(),
                            ),
                          );
                        },
                        child: Stack(
                          children: [
                            // Main Card Container
                            Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF18181B),
                                    Color(0xFF09090B),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color:
                                      const Color(0xFF34C759).withOpacity(0.3),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF34C759)
                                        .withOpacity(0.2),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Stack(
                                children: [
                                  // Animated gradient overlay
                                  Positioned.fill(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            const Color(0xFF34C759)
                                                .withOpacity(0.2),
                                            const Color(0xFF30D158)
                                                .withOpacity(0.1),
                                            Colors.transparent,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                  ),
                                  // Main content
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        // Icon container with glow
                                        Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            // Glow effect
                                            Container(
                                              width: 48,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                gradient: const RadialGradient(
                                                  colors: [
                                                    Color(0xFF34C759),
                                                    Colors.transparent,
                                                  ],
                                                ),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            // Icon
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [
                                                    Color(0xFF34C759),
                                                    Color(0xFF30D158),
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: const Icon(
                                                Icons.notifications,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 16),
                                        // Text content
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'New Booking',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Check your notifications',
                                                style: TextStyle(
                                                  color: const Color(0xFF34C759)
                                                      .withOpacity(0.8),
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Animated dots
                                        Row(
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: const BoxDecoration(
                                                color: Color(0xFF34C759),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF34C759)
                                                    .withOpacity(0.5),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF34C759)
                                                    .withOpacity(0.3),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Notification badge with ping animation
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Ping animation background
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: Colors.red.withOpacity(0.4),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  // Badge
                                  Container(
                                    width: 16,
                                    height: 16,
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '$_pendingBookingsCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Show empty state if no pending bookings
                    if (_pendingBookingsCount == 0) ...[
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No Pending Bookings',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'New booking requests will appear here',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          floatingActionButton: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // QR Scanner Button - Animated
              AnimatedBuilder(
                animation: _qrAnimationController,
                builder: (context, child) {
                  final pulseValue =
                      math.sin(_qrAnimationController.value * 2 * math.pi);
                  final scale = 1.0 + (pulseValue * 0.1);
                  final glowIntensity = 0.3 + (pulseValue * 0.2);

                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF11998E)
                                .withOpacity(glowIntensity),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: FloatingActionButton(
                        onPressed: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const QRScannerScreen(),
                            ),
                          );

                          // Handle QR scanner result
                          if (result != null && result is Map) {
                            print('📱 [HOME] QR Result: $result');
                            if (result['action'] == 'viewBooking') {
                              // Navigate to My Bookings Screen with highlighted booking
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MyBookingsScreen(
                                    highlightedBookingId: result['bookingId'],
                                    autoOpenBooking: true,
                                  ),
                                ),
                              );

                              // Show success message
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                        '✓ Booking verified! Review and activate.'),
                                    backgroundColor: const Color(0xFF11998E),
                                    behavior: SnackBarBehavior.floating,
                                    duration: const Duration(seconds: 3),
                                  ),
                                );
                              }
                            }
                          }
                        },
                        heroTag: 'qr_scanner',
                        backgroundColor: const Color(0xFF11998E),
                        child: Transform.rotate(
                          angle: pulseValue * 0.1,
                          child: const Icon(Icons.qr_code_scanner,
                              color: Colors.white),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              // Chat Button - Animated
              AnimatedBuilder(
                animation: _chatAnimationController,
                builder: (context, child) {
                  final pulseValue =
                      math.sin(_chatAnimationController.value * 2 * math.pi);
                  final scale = 1.0 + (pulseValue * 0.08);
                  final glowIntensity = 0.2 + (pulseValue * 0.15);
                  final wobble =
                      math.sin(_chatAnimationController.value * 4 * math.pi) *
                          0.05;

                  return Transform.scale(
                    scale: scale,
                    child: Transform.rotate(
                      angle: wobble,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF11998E)
                                  .withOpacity(glowIntensity),
                              blurRadius: 15,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                        child: FloatingActionButton.extended(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ChatListScreen(),
                              ),
                            );
                          },
                          heroTag: 'chat',
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF11998E),
                          icon: Transform.scale(
                            scale: 1.0 + (pulseValue * 0.1),
                            child: const Icon(Icons.chat_bubble_rounded),
                          ),
                          label: const Text(
                            'Chat',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// Revenue Page
class RevenuePage extends StatefulWidget {
  const RevenuePage({super.key});

  @override
  State<RevenuePage> createState() => _RevenuePageState();
}

class _RevenuePageState extends State<RevenuePage> {
  bool _showLast7Days = false;

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (userId == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to view revenue')),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Revenue & Analytics'),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
            // Navigate back to home page via bottom navigation
            final homeScreen =
                context.findAncestorStateOfType<_OwnerHomeScreenState>();
            homeScreen?.setState(() {
              homeScreen._currentIndex = 0;
            });
          },
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF11998E),
              Color(0xFF38EF7D),
            ],
          ),
        ),
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('space_owner_payments')
                .where('spaceOwnerId', isEqualTo: userId)
                .snapshots(),
            builder: (context, snapshot) {
              print(
                  '📊 [REVENUE] StreamBuilder state: ${snapshot.connectionState}');
              print('📊 [REVENUE] Has data: ${snapshot.hasData}');
              print(
                  '📊 [REVENUE] Docs count: ${snapshot.data?.docs.length ?? 0}');

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Colors.white),
                      SizedBox(height: 16),
                      Text(
                        'Loading revenue data...',
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                );
              }

              if (snapshot.hasError) {
                print('❌ [REVENUE] Error: ${snapshot.error}');
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, color: Colors.white, size: 48),
                      const SizedBox(height: 16),
                      Text(
                        'Error: ${snapshot.error}',
                        style: const TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                print('📊 [REVENUE] No payments found');
                return _buildEmptyState();
              }

              final payments = snapshot.data!.docs;
              print('💰 [REVENUE] Processing ${payments.length} payments');

              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              final last7Days = today.subtract(const Duration(days: 7));

              // Calculate totals
              double totalRevenue = 0;
              double cashTotal = 0;
              double cardTotal = 0;
              double todayRevenue = 0;
              int todayBookings = 0;
              double last7DaysRevenue = 0;

              final dateRange = _showLast7Days ? last7Days : today;

              for (var doc in payments) {
                final data = doc.data() as Map<String, dynamic>;
                final amount = (data['amount'] ?? 0).toDouble();
                final paymentMethod =
                    (data['paymentMethod'] ?? '').toString().toLowerCase();
                final paymentDate =
                    (data['paymentDate'] as Timestamp?)?.toDate();

                print(
                    '💳 [REVENUE] Payment: amount=$amount, method=$paymentMethod, date=$paymentDate');

                totalRevenue += amount;

                if (paymentMethod == 'cash') {
                  cashTotal += amount;
                  print('💵 [REVENUE] Cash payment: $amount');
                } else if (paymentMethod == 'card') {
                  cardTotal += amount;
                  print('💳 [REVENUE] Card payment: $amount');
                }

                if (paymentDate != null) {
                  final paymentDay = DateTime(
                      paymentDate.year, paymentDate.month, paymentDate.day);

                  if (paymentDay == today) {
                    todayRevenue += amount;
                    todayBookings++;
                  }

                  if (paymentDate.isAfter(last7Days)) {
                    last7DaysRevenue += amount;
                  }
                }
              }

              final displayRevenue =
                  _showLast7Days ? last7DaysRevenue : todayRevenue;

              return LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Total Sales Card
                            _buildSalesCard(
                              title: 'Total Sales',
                              amount: totalRevenue,
                              icon: Icons.attach_money,
                              color: const Color(0xFF10B981),
                            ),
                            const SizedBox(height: 12),

                            // Cash and Card breakdown
                            Row(
                              children: [
                                Expanded(
                                  child: _buildPaymentCard(
                                    title: 'Cash',
                                    amount: cashTotal,
                                    icon: Icons.money,
                                    color: const Color(0xFF10B981),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildPaymentCard(
                                    title: 'Card',
                                    amount: cardTotal,
                                    icon: Icons.credit_card,
                                    color: const Color(0xFF3d8bff),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Performance Analytics Card with Today's data
                            _buildPerformanceCard(
                              todayBookings: todayBookings,
                              todayRevenue: todayRevenue,
                              displayRevenue: displayRevenue,
                              showLast7Days: _showLast7Days,
                              onToggle: () {
                                setState(() {
                                  _showLast7Days = !_showLast7Days;
                                });
                              },
                            ),
                            const SizedBox(height: 12),

                            // Total Orders Button - Click to view Order History
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const OrderHistoryScreen(),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFF11998E),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 2,
                                ),
                                child: const Text(
                                  'VIEW ORDER HISTORY',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Monthly Revenue Chart
                            MonthlyRevenueChart(payments: payments),
                            const SizedBox(height: 12),

                            // Weekly Revenue Chart
                            WeeklyRevenueChart(payments: payments),
                            const SizedBox(height: 12),

                            // Category Pie Chart
                            CategoryPieChart(payments: payments),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 80,
            color: Colors.white.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No payments yet',
            style: TextStyle(
              fontSize: 20,
              color: Colors.white.withOpacity(0.8),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Complete bookings to see your revenue',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalesCard({
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rs. ${amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard({
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Rs. ${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceCard({
    required int todayBookings,
    required double todayRevenue,
    required double displayRevenue,
    required bool showLast7Days,
    required VoidCallback onToggle,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Performance Analysis',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          // Bar chart showing today's bookings
          _buildBarChart(todayBookings),
          const SizedBox(height: 20),
          // Today's stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today\'s Bookings',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$todayBookings',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF11998E),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    showLast7Days ? 'Last 7 Days' : 'Today\'s Revenue',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rs. ${displayRevenue.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF10B981),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Toggle button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onToggle,
              icon: Icon(
                showLast7Days ? Icons.today : Icons.date_range,
                size: 18,
              ),
              label: Text(showLast7Days ? 'Show Today' : 'Show Last 7 Days'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF11998E),
                side: const BorderSide(color: Color(0xFF11998E)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(int todayBookings) {
    final now = DateTime.now();
    final daysOfWeek = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final currentDay = now.weekday - 1; // 0-6 (Mon-Sun)

    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(7, (index) {
          final isToday = index == currentDay;
          final height = isToday ? todayBookings * 8.0 : 20.0;
          final maxHeight = 100.0;
          final barHeight = height > maxHeight ? maxHeight : height;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isToday && todayBookings > 0)
                    Text(
                      '$todayBookings',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF11998E),
                      ),
                    ),
                  const SizedBox(height: 4),
                  Container(
                    height: barHeight < 20 ? 20 : barHeight,
                    decoration: BoxDecoration(
                      color: isToday
                          ? const Color(0xFF11998E)
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    daysOfWeek[index],
                    style: TextStyle(
                      fontSize: 11,
                      color: isToday
                          ? const Color(0xFF11998E)
                          : Colors.grey.shade600,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// My Space Page
class MySpacePage extends StatefulWidget {
  const MySpacePage({super.key});

  @override
  State<MySpacePage> createState() => _MySpacePageState();
}

class _MySpacePageState extends State<MySpacePage> {
  int _totalSpaces = 0;

  // Slot data from space_owners collection
  int _bikeSlots = 0;
  int _carSlots = 0;
  int _busSlots = 0;
  int _threeWheelSlots = 0;
  int _lorrySlots = 0;

  // Vehicle categories with slot IDs
  Map<String, dynamic>? _vehicleCategories;

  @override
  void initState() {
    super.initState();
    _loadOwnerSlotData();
  }

  // Load slot data from space_owners or pending_owners collection
  void _loadOwnerSlotData() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      print('⚠️ MySpacePage: No current user');
      return;
    }

    print('🔍 MySpacePage: Loading slot data for user: ${currentUser.uid}');

    // First try space_owners collection
    FirebaseFirestore.instance
        .collection('space_owners')
        .doc(currentUser.uid)
        .snapshots()
        .listen((snapshot) {
      print(
          '📊 MySpacePage: space_owners snapshot - exists: ${snapshot.exists}');
      if (mounted && snapshot.exists) {
        final data = snapshot.data();
        print('📊 MySpacePage: Raw space_owners data: $data');
        print('📊 MySpacePage: Available fields: ${data?.keys.toList()}');
        print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        print('🔍 DETAILED FIELD CHECK in space_owners:');
        print(
            '   bikeSlots: ${data?['bikeSlots']} (exists: ${data?.containsKey('bikeSlots')})');
        print(
            '   carSlots: ${data?['carSlots']} (exists: ${data?.containsKey('carSlots')})');
        print(
            '   vehicleCategories: ${data?['vehicleCategories']} (exists: ${data?.containsKey('vehicleCategories')})');
        print(
            '   slotSummary: ${data?['slotSummary']} (exists: ${data?.containsKey('slotSummary')})');
        print(
            '   kycStep5Data: ${data?['kycStep5Data']} (exists: ${data?.containsKey('kycStep5Data')})');
        print(
            '   spaceDetails: ${data?['spaceDetails']} (exists: ${data?.containsKey('spaceDetails')})');
        print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

        // Read from multiple possible locations
        final spaceDetails = data?['spaceDetails'];
        final kycData = data?['kycData'];

        // Try to find vehicleCategories in multiple locations
        Map<String, dynamic>? vehicleCategories;

        // Location 1: Root level
        if (data?['vehicleCategories'] != null &&
            data?['vehicleCategories'] is Map) {
          vehicleCategories =
              Map<String, dynamic>.from(data!['vehicleCategories']);
          print('📍 Found vehicleCategories at ROOT LEVEL');
        }
        // Location 2: Inside kycData object (MOST COMMON)
        else if (kycData != null &&
            kycData is Map &&
            kycData['vehicleCategories'] != null) {
          vehicleCategories =
              Map<String, dynamic>.from(kycData['vehicleCategories']);
          print('📍 Found vehicleCategories inside kycData object');
        }

        // Also check for slotSummary
        Map<String, dynamic>? slotSummary;
        if (data?['slotSummary'] != null && data?['slotSummary'] is Map) {
          slotSummary = Map<String, dynamic>.from(data!['slotSummary']);
          print('📍 Found slotSummary at ROOT LEVEL');
        } else if (kycData != null &&
            kycData is Map &&
            kycData['slotSummary'] != null) {
          slotSummary = Map<String, dynamic>.from(kycData['slotSummary']);
          print('📍 Found slotSummary inside kycData object');
        }

        int bikeSlots = 0;
        int carSlots = 0;
        int busSlots = 0;
        int threeWheelSlots = 0;
        int lorrySlots = 0;

        // PRIORITY 1: Try slotSummary first (most reliable single source)
        if (slotSummary != null) {
          print('✅ MySpacePage: Reading from slotSummary');
          bikeSlots = (slotSummary['bikeSlots'] ?? 0) as int;
          carSlots = (slotSummary['carSlots'] ?? 0) as int;
          busSlots = (slotSummary['busSlots'] ?? 0) as int;
          threeWheelSlots = (slotSummary['threeWheelSlots'] ?? 0) as int;
          lorrySlots = (slotSummary['lorrySlots'] ?? 0) as int;
          print(
              '   📊 Slots from summary: bike=$bikeSlots, car=$carSlots, bus=$busSlots, 3wheel=$threeWheelSlots, lorry=$lorrySlots');
        }
        // PRIORITY 2: Try vehicleCategories (has slot counts and IDs)
        else if (vehicleCategories != null) {
          print('✅ MySpacePage: Reading from vehicleCategories');

          // Extract slot counts from vehicleCategories
          final categories = vehicleCategories;
          if (categories.containsKey('bike') && categories['bike'] is Map) {
            final bikeData = categories['bike'] as Map;
            // Try: count, total, available
            bikeSlots = (bikeData['count'] ??
                bikeData['total'] ??
                bikeData['available'] ??
                0) as int;
            print('   🏍️  Bike: $bikeSlots slots (data: $bikeData)');
          }

          if (categories.containsKey('car') && categories['car'] is Map) {
            final carData = categories['car'] as Map;
            carSlots = (carData['count'] ??
                carData['total'] ??
                carData['available'] ??
                0) as int;
            print('   🚗 Car: $carSlots slots (data: $carData)');
          }

          if (categories.containsKey('bus') && categories['bus'] is Map) {
            final busData = categories['bus'] as Map;
            busSlots = (busData['count'] ??
                busData['total'] ??
                busData['available'] ??
                0) as int;
            print('   🚌 Bus: $busSlots slots (data: $busData)');
          }

          if (categories.containsKey('threeWheel') &&
              categories['threeWheel'] is Map) {
            final threeWheelData = categories['threeWheel'] as Map;
            threeWheelSlots = (threeWheelData['count'] ??
                threeWheelData['total'] ??
                threeWheelData['available'] ??
                0) as int;
            print(
                '   🛺 Three Wheeler: $threeWheelSlots slots (data: $threeWheelData)');
          }

          if (categories.containsKey('lorry') && categories['lorry'] is Map) {
            final lorryData = categories['lorry'] as Map;
            lorrySlots = (lorryData['count'] ??
                lorryData['total'] ??
                lorryData['available'] ??
                0) as int;
            print('   🚛 Lorry: $lorrySlots slots (data: $lorryData)');
          }
        }
        // PRIORITY 2: Try ROOT LEVEL (migrated from pending_owners)
        else if (data?['bikeSlots'] != null || data?['carSlots'] != null) {
          bikeSlots =
              (data?['bikeSlots'] is int) ? data!['bikeSlots'] as int : 0;
          carSlots = (data?['carSlots'] is int) ? data!['carSlots'] as int : 0;
          busSlots = (data?['busSlots'] is int) ? data!['busSlots'] as int : 0;
          threeWheelSlots = (data?['threeWheelSlots'] is int)
              ? data!['threeWheelSlots'] as int
              : 0;
          lorrySlots =
              (data?['lorrySlots'] is int) ? data!['lorrySlots'] as int : 0;
          print('✅ MySpacePage: Reading from ROOT LEVEL (migrated data)');
          print(
              '   📊 Slots found: bike=$bikeSlots, car=$carSlots, bus=$busSlots');
        }
        // PRIORITY 3: Try spaceDetails object
        else if (spaceDetails != null && spaceDetails is Map) {
          bikeSlots = (spaceDetails['bikeCount'] is int)
              ? spaceDetails['bikeCount'] as int
              : 0;
          carSlots = (spaceDetails['carCount'] is int)
              ? spaceDetails['carCount'] as int
              : 0;
          busSlots = (spaceDetails['busCount'] is int)
              ? spaceDetails['busCount'] as int
              : 0;
          threeWheelSlots = (spaceDetails['threeWheelCount'] is int)
              ? spaceDetails['threeWheelCount'] as int
              : 0;
          lorrySlots = (spaceDetails['lorryCount'] is int)
              ? spaceDetails['lorryCount'] as int
              : 0;
          print('✅ MySpacePage: Reading from spaceDetails object');
        }
        // PRIORITY 4: No data found
        else {
          print('⚠️ MySpacePage: No slot data found in any location');
        }

        final total =
            bikeSlots + carSlots + busSlots + threeWheelSlots + lorrySlots;

        print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        print('📊 MySpacePage: SLOT DATA (Approved)');
        print('🏍️  Bike Slots: $bikeSlots');
        print('🚗 Car Slots: $carSlots');
        print('🚌 Bus Slots: $busSlots');
        print('🛺 Three Wheel Slots: $threeWheelSlots');
        print('🚛 Lorry Slots: $lorrySlots');
        print('📦 Total Spaces: $total');
        if (vehicleCategories != null) {
          print(
              '📋 Vehicle Categories Available: ${vehicleCategories.keys.toList()}');
        }
        print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

        if (mounted) {
          setState(() {
            _bikeSlots = bikeSlots;
            _carSlots = carSlots;
            _busSlots = busSlots;
            _threeWheelSlots = threeWheelSlots;
            _lorrySlots = lorrySlots;
            _totalSpaces = total;
            _vehicleCategories = vehicleCategories;
          });
        }
      } else {
        // Not in space_owners - check pending_owners ONCE (no listener)
        FirebaseFirestore.instance
            .collection('pending_owners')
            .doc(currentUser.uid)
            .get()
            .then((pendingSnapshot) {
          if (!mounted) return;

          if (pendingSnapshot.exists) {
            final data = pendingSnapshot.data();
            print('📊 MySpacePage: Found in pending_owners');

            // Read from spaceDetails object or kycData
            final spaceDetails = data?['spaceDetails'];
            final kycData = data?['kycData'];
            int bikeSlots = 0;
            int carSlots = 0;
            int busSlots = 0;
            int threeWheelSlots = 0;
            int lorrySlots = 0;

            // Try slotSummary first
            Map<String, dynamic>? slotSummary;
            if (data?['slotSummary'] != null && data?['slotSummary'] is Map) {
              slotSummary = Map<String, dynamic>.from(data!['slotSummary']);
            } else if (kycData != null &&
                kycData is Map &&
                kycData['slotSummary'] != null) {
              slotSummary = Map<String, dynamic>.from(kycData['slotSummary']);
            }

            if (slotSummary != null) {
              bikeSlots = (slotSummary['bikeSlots'] ?? 0) as int;
              carSlots = (slotSummary['carSlots'] ?? 0) as int;
              busSlots = (slotSummary['busSlots'] ?? 0) as int;
              threeWheelSlots = (slotSummary['threeWheelSlots'] ?? 0) as int;
              lorrySlots = (slotSummary['lorrySlots'] ?? 0) as int;
            } else if (spaceDetails != null && spaceDetails is Map) {
              bikeSlots = (spaceDetails['bikeCount'] is int)
                  ? spaceDetails['bikeCount'] as int
                  : 0;
              carSlots = (spaceDetails['carCount'] is int)
                  ? spaceDetails['carCount'] as int
                  : 0;
              busSlots = (spaceDetails['busCount'] is int)
                  ? spaceDetails['busCount'] as int
                  : 0;
            }

            final total =
                bikeSlots + carSlots + busSlots + threeWheelSlots + lorrySlots;

            if (mounted) {
              setState(() {
                _bikeSlots = bikeSlots;
                _carSlots = carSlots;
                _busSlots = busSlots;
                _threeWheelSlots = threeWheelSlots;
                _lorrySlots = lorrySlots;
                _totalSpaces = total;
              });
            }
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('My Parking Spaces'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF11998E),
              Color(0xFF38EF7D),
            ],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              // Show message if no slots configured
              if (_totalSpaces == 0) ...[
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Parking Slots Configured',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your KYC data has been loaded. Vehicle slot information will appear here once configured.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Parking Space Types - Show based on space_owners slot data with slot IDs
              if (_bikeSlots > 0)
                _buildVehicleCategoryCard(
                  'Bike Parking',
                  '🏍️',
                  'bike',
                  _bikeSlots,
                  const Color(0xFF3d8bff),
                ),
              if (_carSlots > 0)
                _buildVehicleCategoryCard(
                  'Car Parking',
                  '🚗',
                  'car',
                  _carSlots,
                  const Color(0xFF10B981),
                ),
              if (_busSlots > 0)
                _buildVehicleCategoryCard(
                  'Bus Parking',
                  '🚌',
                  'bus',
                  _busSlots,
                  const Color(0xFFFFB340),
                ),
              if (_threeWheelSlots > 0)
                _buildVehicleCategoryCard(
                  'Three Wheeler Parking',
                  '🛺',
                  'threeWheel',
                  _threeWheelSlots,
                  const Color(0xFFFF6B6B),
                ),
              if (_lorrySlots > 0)
                _buildVehicleCategoryCard(
                  'Lorry Parking',
                  '🚛',
                  'lorry',
                  _lorrySlots,
                  const Color(0xFF9B59B6),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: Navigate to Add Space screen
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Add Space feature coming soon!'),
              backgroundColor: Color(0xFF11998E),
            ),
          );
        },
        backgroundColor: const Color(0xFF11998E),
        icon: const Icon(Icons.add),
        label: const Text('Add Space'),
      ),
    );
  }

  // New widget to display vehicle category with slot IDs
  Widget _buildVehicleCategoryCard(
    String title,
    String emoji,
    String categoryKey,
    int totalSlots,
    Color color,
  ) {
    // Get slot IDs from vehicleCategories
    List<String> slotIds = [];
    int available = totalSlots;
    int booked = 0;

    if (_vehicleCategories != null &&
        _vehicleCategories!.containsKey(categoryKey)) {
      final category = _vehicleCategories![categoryKey];
      if (category is Map) {
        available = category['available'] ?? totalSlots;
        booked = category['booked'] ?? 0;
        if (category['slotIds'] != null && category['slotIds'] is List) {
          slotIds = List<String>.from(category['slotIds']);
        }
      }
    }

    // Stream bookings to get real-time slot status
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('driver_bookings')
          .where('status', whereIn: ['booking', 'active']).snapshots(),
      builder: (context, snapshot) {
        // Build map of slotId -> booking status
        Map<String, String> slotBookingStatus = {};

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final slotId = data['slotId'] as String?;
            final status = data['status'] as String?;

            if (slotId != null && status != null) {
              slotBookingStatus[slotId] = status;
            }
          }
        }

        return _buildVehicleCategoryCardContent(
          title,
          emoji,
          categoryKey,
          totalSlots,
          color,
          slotIds,
          available,
          booked,
          slotBookingStatus,
        );
      },
    );
  }

  Widget _buildVehicleCategoryCardContent(
    String title,
    String emoji,
    String categoryKey,
    int totalSlots,
    Color color,
    List<String> slotIds,
    int available,
    int booked,
    Map<String, String> slotBookingStatus,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  emoji,
                  style: const TextStyle(fontSize: 32),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.inventory_2_outlined,
                            size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          '$totalSlots total slots',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$available Available',
                      style: const TextStyle(
                        color: Color(0xFF10B981),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (booked > 0) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$booked Booked',
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),

          // Slot IDs Display
          if (slotIds.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.tag, size: 16, color: color),
                const SizedBox(width: 8),
                Text(
                  'Slot IDs (${slotIds.length})',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: slotIds.take(10).map((slotId) {
                // Extract just the last part after underscore (e.g., "001" from "XXX_CAR_001")
                String displayId = slotId;
                if (slotId.contains('_')) {
                  displayId = slotId.split('_').last;
                }

                // Get booking status for this slot
                String? bookingStatus = slotBookingStatus[slotId];

                // Determine slot color based on booking status
                Color slotColor;
                Color slotBorderColor;
                if (bookingStatus == 'active') {
                  // Darker red for active bookings
                  slotColor = Colors.red.shade700.withOpacity(0.2);
                  slotBorderColor = Colors.red.shade700;
                } else if (bookingStatus == 'booking') {
                  // Red for booked slots
                  slotColor = Colors.red.shade300.withOpacity(0.2);
                  slotBorderColor = Colors.red.shade300;
                } else {
                  // Default category color for available slots
                  slotColor = color.withOpacity(0.1);
                  slotBorderColor = color.withOpacity(0.3);
                }

                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: slotColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: slotBorderColor),
                  ),
                  child: Text(
                    displayId,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: bookingStatus != null
                          ? (bookingStatus == 'active'
                              ? Colors.red.shade900
                              : Colors.red.shade700)
                          : color,
                      fontFamily: 'monospace',
                    ),
                  ),
                );
              }).toList(),
            ),
            if (slotIds.length > 10) ...[
              const SizedBox(height: 8),
              Text(
                '+${slotIds.length - 10} more slots',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ] else ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'No slot IDs available. They will be generated automatically.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Profile Page
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // Owner data from Firestore
  String? _ownerName;
  String? _ownerEmail;
  String? _ownerPhone;
  String? _ownerAddress;
  String? _profileImageBase64;
  String? _kycStatus;
  DateTime? _approvedAt;
  String? _selectedDistrict;

  // Stream subscriptions for cleanup
  StreamSubscription? _spaceOwnersSubscription;
  StreamSubscription? _pendingOwnersSubscription;

  @override
  void initState() {
    super.initState();
    // Data will be loaded from SpaceOwnerAuthService via Consumer in build method
    _loadAdditionalData();
  }

  void _loadAdditionalData() {
    // Load additional data like profile image that's not in SpaceOwner model
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      print('⚠️ ProfilePage: No current user');
      return;
    }

    print(
        '🔍 ProfilePage: Loading additional data for user: ${currentUser.uid}');

    // Listen to pending_owners FIRST (primary source for KYC data)
    _pendingOwnersSubscription = FirebaseFirestore.instance
        .collection('pending_owners')
        .doc(currentUser.uid)
        .snapshots()
        .listen((pendingSnapshot) {
      if (mounted && pendingSnapshot.exists) {
        final data = pendingSnapshot.data();
        print('📊 ProfilePage: pending_owners data received (PRIMARY SOURCE)');

        setState(() {
          // Load all KYC-related data from pending_owners
          if (data?['kycData'] != null &&
              data?['kycData']['livePhoto'] != null) {
            _profileImageBase64 = data?['kycData']['livePhoto'];
            print('   ✅ Loaded profile image from pending_owners kycData');
          } else if (data?['kycStep1Data'] != null &&
              data?['kycStep1Data']['livePhoto'] != null) {
            _profileImageBase64 = data?['kycStep1Data']['livePhoto'];
            print('   ✅ Loaded profile image from pending_owners kycStep1Data');
          }

          if (data?['selectedDistrict'] != null) {
            _selectedDistrict = data?['selectedDistrict'];
            print(
                '   ✅ Loaded district from pending_owners: $_selectedDistrict');
          }

          // Load KYC status from pending_owners (more up-to-date)
          if (data?['kycStatus'] != null) {
            _kycStatus = data?['kycStatus'];
            print('   ✅ Loaded KYC status from pending_owners: $_kycStatus');
          }

          // Load additional owner info from pending_owners
          if (data?['phoneNumber'] != null) {
            _ownerPhone = data?['phoneNumber'];
            print('   ✅ Loaded phone from pending_owners: $_ownerPhone');
          }
          if (data?['address'] != null) {
            _ownerAddress = data?['address'];
            print('   ✅ Loaded address from pending_owners: $_ownerAddress');
          }
          if (data?['fullName'] != null) {
            _ownerName = data?['fullName'];
            print('   ✅ Loaded name from pending_owners: $_ownerName');
          }
          if (data?['email'] != null) {
            _ownerEmail = data?['email'];
            print('   ✅ Loaded email from pending_owners: $_ownerEmail');
          }
        });
      }
    });

    // Listen to space_owners as SECONDARY (for approved data like approvedAt)
    _spaceOwnersSubscription = FirebaseFirestore.instance
        .collection('space_owners')
        .doc(currentUser.uid)
        .snapshots()
        .listen((spaceSnapshot) {
      if (mounted && spaceSnapshot.exists) {
        final data = spaceSnapshot.data();
        print('📊 ProfilePage: space_owners data received (SECONDARY SOURCE)');

        setState(() {
          // Only load data that's unique to space_owners (like approvedAt)
          if (data?['approvedAt'] != null) {
            _approvedAt = (data?['approvedAt'] as Timestamp).toDate();
            print('   ✅ Loaded approvedAt from space_owners: $_approvedAt');
          }

          // Update KYC status if it's approved in space_owners
          if (data?['kycStatus'] == 'approved') {
            _kycStatus = 'approved';
            print('   ✅ Updated KYC status to approved from space_owners');
          }

          // Fallback data only if not already loaded from pending_owners
          if (_profileImageBase64 == null) {
            if (data?['kycData'] != null &&
                data?['kycData']['livePhoto'] != null) {
              _profileImageBase64 = data?['kycData']['livePhoto'];
              print('   ✅ Fallback: Loaded profile image from space_owners');
            } else if (data?['kycStep1Data'] != null &&
                data?['kycStep1Data']['livePhoto'] != null) {
              _profileImageBase64 = data?['kycStep1Data']['livePhoto'];
              print(
                  '   ✅ Fallback: Loaded profile image from space_owners kycStep1Data');
            }
          }

          if (_selectedDistrict == null && data?['selectedDistrict'] != null) {
            _selectedDistrict = data?['selectedDistrict'];
            print('   ✅ Fallback: Loaded district from space_owners');
          }
        });
      }
    });
  }

  @override
  void dispose() {
    // Cancel all stream subscriptions to prevent setState after dispose
    _spaceOwnersSubscription?.cancel();
    _pendingOwnersSubscription?.cancel();
    super.dispose();
  }

  Future<void> _uploadPhoto() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Update Profile Picture',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Color(0xFF11998E)),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const EditProfileScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.photo_library, color: Color(0xFF11998E)),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const EditProfileScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SpaceOwnerAuthService>(
      builder: (context, authService, child) {
        // Get owner data from SpaceOwnerAuthService
        final owner = authService.currentOwner;

        // Use owner data directly for display (no setState needed in Consumer builder)
        final ownerName = owner?.fullName ?? _ownerName ?? 'Space Owner';
        final ownerEmail = owner?.email ?? _ownerEmail ?? '';
        final ownerPhone = owner?.phoneNumber ?? _ownerPhone;
        final ownerAddress = owner?.address ?? _ownerAddress;
        final kycStatus =
            owner?.kycStatus.toString().split('.').last ?? _kycStatus;

        return Scaffold(
          extendBodyBehindAppBar: true,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF11998E),
                  Color(0xFF38EF7D),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Header Section
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        // Profile Picture with Upload
                        GestureDetector(
                          onTap: _uploadPhoto,
                          child: Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 20,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 50,
                                  backgroundColor: const Color(0xFF11998E),
                                  backgroundImage: _profileImageBase64 != null
                                      ? MemoryImage(
                                          base64Decode(_profileImageBase64!),
                                        )
                                      : null,
                                  child: _profileImageBase64 == null
                                      ? const Icon(
                                          Icons.person,
                                          size: 50,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF11998E),
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt,
                                    size: 18,
                                    color: Color(0xFF11998E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Column(
                          children: [
                            Text(
                              ownerName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ownerEmail,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                            if (ownerPhone != null) const SizedBox(height: 4),
                            if (ownerPhone != null)
                              Text(
                                ownerPhone,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Profile Options
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(30),
                          topRight: Radius.circular(30),
                        ),
                      ),
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          // KYC Verification Status Badge
                          if (kycStatus != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: kycStatus == 'approved'
                                      ? [
                                          const Color(0xFF11998E),
                                          const Color(0xFF38EF7D),
                                        ]
                                      : kycStatus == 'pending'
                                          ? [
                                              const Color(0xFFFFA726),
                                              const Color(0xFFFF9800),
                                            ]
                                          : [
                                              const Color(0xFFFF6B6B),
                                              const Color(0xFFFF8E53),
                                            ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: (kycStatus == 'approved'
                                            ? const Color(0xFF11998E)
                                            : kycStatus == 'pending'
                                                ? const Color(0xFFFFA726)
                                                : const Color(0xFFFF6B6B))
                                        .withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      kycStatus == 'approved'
                                          ? Icons.verified
                                          : kycStatus == 'pending'
                                              ? Icons.pending_actions
                                              : Icons.warning_amber_rounded,
                                      color: kycStatus == 'approved'
                                          ? const Color(0xFF11998E)
                                          : kycStatus == 'pending'
                                              ? const Color(0xFFFFA726)
                                              : const Color(0xFFFF6B6B),
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          kycStatus == 'approved'
                                              ? '✓ Verified Account'
                                              : kycStatus == 'pending'
                                                  ? 'KYC Under Review'
                                                  : 'Complete KYC',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          kycStatus == 'approved'
                                              ? _approvedAt != null
                                                  ? 'Verified on ${_approvedAt!.day}/${_approvedAt!.month}/${_approvedAt!.year}'
                                                  : 'Your account is verified'
                                              : kycStatus == 'pending'
                                                  ? 'Admin is reviewing your documents'
                                                  : 'Upload your documents to get verified',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    kycStatus == 'approved'
                                        ? Icons.check_circle
                                        : kycStatus == 'pending'
                                            ? Icons.hourglass_empty
                                            : Icons.arrow_forward,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ],
                              ),
                            ),

                          // Owner Information Card
                          _buildInfoCard(
                            'Owner Information',
                            [
                              _buildInfoRow(Icons.person, 'Name', ownerName),
                              _buildInfoRow(Icons.location_on, 'Address',
                                  ownerAddress ?? 'Not provided'),
                              _buildInfoRow(Icons.phone, 'Phone',
                                  ownerPhone ?? 'Not provided'),
                              _buildInfoRow(Icons.email, 'Email', ownerEmail),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // District Pricing Card
                          _buildDistrictPricingCard(),
                          const SizedBox(height: 16),

                          // Space Details Card
                          _buildInfoCard(
                            'Space Details',
                            [
                              _buildInfoRow(Icons.location_city, 'Location',
                                  'Colombo, Sri Lanka'),
                              _buildInfoRow(Icons.local_parking, 'Total Spaces',
                                  '12 Parking Spots'),
                              _buildInfoRow(
                                  Icons.access_time, 'Operating Hours', '24/7'),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Menu Options
                          _buildProfileOption(
                            Icons.edit_outlined,
                            'Edit Profile',
                            () => _showEditProfileDialog(),
                          ),
                          _buildProfileOption(
                            Icons.credit_card_outlined,
                            'Payment Methods',
                            () => _showPaymentMethodsDialog(),
                          ),
                          _buildProfileOption(
                            Icons.notifications_outlined,
                            'Notifications',
                            () => _showNotificationsDialog(),
                          ),
                          _buildProfileOption(
                            Icons.settings_outlined,
                            'Settings',
                            () => _showSettingsDialog(),
                          ),
                          _buildProfileOption(
                            Icons.help_outline,
                            'Help & Support',
                            () => _showHelpSupportDialog(),
                          ),
                          const SizedBox(height: 16),
                          _buildProfileOption(
                            Icons.logout,
                            'Logout',
                            () => _showLogoutDialog(),
                            isDestructive: true,
                          ),
                        ],
                      ),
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

  Widget _buildDistrictPricingCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF11998E).withOpacity(0.1),
            const Color(0xFF38EF7D).withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF11998E).withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_city,
                  color: const Color(0xFF11998E), size: 24),
              const SizedBox(width: 8),
              const Text(
                'District Pricing',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF11998E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // District Dropdown
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _selectedDistrict == null
                    ? Colors.orange.withOpacity(0.5)
                    : const Color(0xFF11998E).withOpacity(0.3),
                width: _selectedDistrict == null ? 2 : 1,
              ),
            ),
            child: DropdownButtonFormField<String>(
              value: _selectedDistrict,
              decoration: InputDecoration(
                labelText: 'Select Your District',
                prefixIcon: Icon(
                  Icons.location_on,
                  color: _selectedDistrict == null
                      ? Colors.orange
                      : const Color(0xFF11998E),
                ),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              hint: const Text('Choose district for pricing'),
              items: DistrictPricing.allDistricts.map((district) {
                return DropdownMenuItem(
                  value: district,
                  child: Text(district),
                );
              }).toList(),
              onChanged: (value) async {
                if (value != null) {
                  setState(() {
                    _selectedDistrict = value;
                  });

                  // Get pricing for selected district
                  final pricing = DistrictPricing.getPricing(value);

                  // Save to Firestore
                  final currentUser = FirebaseAuth.instance.currentUser;
                  if (currentUser != null && pricing != null) {
                    try {
                      // Prepare data to save
                      final districtData = {
                        'selectedDistrict': value,
                        'hourlyPricing': {
                          'car': pricing['car'],
                          'bike': pricing['bike'],
                          'threeWheel': pricing['threeWheel'],
                          'bus': pricing['bus'],
                          'lorry': pricing['lorry'],
                        },
                        'pricingUnit':
                            '1 hour', // Specify that these are per-hour rates
                        'pricingUpdatedAt': FieldValue.serverTimestamp(),
                      };

                      // Try space_owners first
                      final spaceOwnerDoc = await FirebaseFirestore.instance
                          .collection('space_owners')
                          .doc(currentUser.uid)
                          .get();

                      if (spaceOwnerDoc.exists) {
                        await FirebaseFirestore.instance
                            .collection('space_owners')
                            .doc(currentUser.uid)
                            .update(districtData);
                      } else {
                        // Update pending_owners
                        await FirebaseFirestore.instance
                            .collection('pending_owners')
                            .doc(currentUser.uid)
                            .update(districtData);
                      }

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '✓ District & Pricing Saved',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$value - Hourly rates updated',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ],
                            ),
                            backgroundColor: const Color(0xFF11998E),
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      print('Error saving district: $e');
                    }
                  }
                }
              },
            ),
          ),

          // Display pricing if district is selected
          if (_selectedDistrict != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.attach_money,
                          color: const Color(0xFF11998E), size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Hourly Rates for $_selectedDistrict',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF11998E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildPricingGrid(),
                ],
              ),
            ),
          ],

          // Warning if district not selected
          if (_selectedDistrict == null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.orange.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: Colors.orange, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Please select your district to view pricing rates',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.orange[800],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPricingGrid() {
    final pricing = DistrictPricing.getPricing(_selectedDistrict!);
    if (pricing == null) return const SizedBox();

    final vehicleTypes = ['car', 'bike', 'threeWheel', 'bus', 'lorry'];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: vehicleTypes.map((vehicleType) {
        final price = pricing[vehicleType];
        if (price == null) return const SizedBox();

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          builder: (context, value, child) {
            return Transform.scale(
              scale: value,
              child: Container(
                width: (MediaQuery.of(context).size.width - 80) / 2,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF11998E).withOpacity(0.1),
                      const Color(0xFF38EF7D).withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF11998E).withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          DistrictPricing.getVehicleIcon(vehicleType),
                          style: const TextStyle(fontSize: 24),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            DistrictPricing.getVehicleName(vehicleType),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Rs. $price',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF11998E),
                      ),
                    ),
                    const Text(
                      'per hour',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }).toList(),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF11998E).withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF11998E),
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF11998E)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileOption(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          icon,
          color: isDestructive ? Colors.red : const Color(0xFF11998E),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isDestructive ? Colors.red : Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: isDestructive ? Colors.red : Colors.grey,
        ),
      ),
    );
  }

  void _showEditProfileDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const EditProfileScreen()),
    );
  }

  void _showPaymentMethodsDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PaymentMethodsScreen()),
    );
  }

  void _showNotificationsDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => const NotificationSettingsScreen()),
    );
  }

  void _showSettingsDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );
  }

  void _showHelpSupportDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AdminChatScreen()),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.logout, color: Colors.red),
              SizedBox(width: 12),
              Text('Logout'),
            ],
          ),
          content: const Text(
            'Are you sure you want to logout?',
            style: TextStyle(fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop(); // Close dialog

                // Show loading indicator
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                    ),
                  ),
                );

                // Perform logout
                final authService = context.read<SpaceOwnerAuthService>();
                await authService.signOut();

                // Navigate to login screen
                if (mounted) {
                  Navigator.of(context).pop(); // Close loading
                  // The main.dart will handle navigation based on auth state
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Logout',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
