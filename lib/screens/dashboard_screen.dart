// screens/driver_dashboard_screen.dart (FULLY WORKING)
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/driver_parking_service.dart';
import '../services/location_service.dart';
import '../services/profile_service.dart';
import '../models/driver_parking.dart';
import '../widgets/parking_request_card.dart';
import 'profile_screen.dart';
import 'parking_map_screen.dart';
import 'wallet_screen.dart';
import 'qr_scanner_screen.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  String _selectedVehicleType = 'car';
  String? _selectedVehicleNumber;
  final TextEditingController _locationController = TextEditingController();
  bool _isLoading = false;
  List<String> _userVehicleNumbers = [];

  final List<Map<String, dynamic>> _vehicleTypes = [
    {
      'type': 'car',
      'icon': Icons.directions_car,
      'label': 'Car',
      'color': Colors.green,
      'image': '🚗',
    },
    {
      'type': 'bike',
      'icon': Icons.motorcycle,
      'label': 'Bike',
      'color': Colors.green,
      'image': '🏍️',
    },
    {
      'type': 'bus',
      'icon': Icons.directions_bus,
      'label': 'Bus',
      'color': Colors.green,
      'image': '🚌',
    },
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _loadUserVehicleNumbers();
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoading = true);
    try {
      final locationService = LocationService();
      final position = await locationService.getCurrentLocation();
      if (position != null) {
        final address = await locationService.getAddressFromLatLng(
          position.latitude,
          position.longitude,
        );
        setState(() {
          _locationController.text = address;
        });
      }
    } catch (e) {
      print('Error getting location: $e');
      // Set default location if GPS fails
      _locationController.text = "Colombo, Sri Lanka";
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadUserVehicleNumbers() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
            
        if (doc.exists) {
          final userData = doc.data()!;
          final List<dynamic> vehicleNumbers = userData['vehicleNumbers'] ?? [];
          setState(() {
            _userVehicleNumbers = vehicleNumbers.cast<String>();
            if (_userVehicleNumbers.isNotEmpty) {
              _selectedVehicleNumber = _userVehicleNumbers.first;
            }
          });
        } else {
          // Create user document if it doesn't exist
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
            'email': user.email,
            'username': user.displayName ?? 'Driver',
            'createdAt': FieldValue.serverTimestamp(),
            'vehicleNumbers': [],
          });
        }
      }
    } catch (e) {
      print('Error loading vehicle numbers: $e');
    }
  }

  Future<void> _submitParkingRequest() async {
    if (_selectedVehicleNumber == null) {
      _showErrorSnackBar('Please select a vehicle number');
      return;
    }

    if (_locationController.text.isEmpty) {
      _showErrorSnackBar('Please enter location');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ParkingMapScreen(
          vehicleType: _selectedVehicleType,
          vehicleNumber: _selectedVehicleNumber!,
        ),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("SmartParky Home"),
        backgroundColor: const Color(0xFF008000),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _getCurrentLocation();
              _loadUserVehicleNumbers();
            },
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeSection(user),
            const SizedBox(height: 24),
            
            _buildLocationSection(),
            const SizedBox(height: 20),
            
            _buildVehicleNumberSection(),
            const SizedBox(height: 20),
            
            _buildVehicleTypeSection(),
            const SizedBox(height: 30),
            
            _buildSubmitButton(),
            const SizedBox(height: 30),
            
            _buildActiveParkingSection(),
            const SizedBox(height: 20),
            
            _buildQuickActions(),
            
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSection(User? user) {
    return StreamBuilder<DocumentSnapshot>(
      stream: user != null
          ? FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots()
          : null,
      builder: (context, snapshot) {
        String username = "Driver";
        
        if (snapshot.hasData && snapshot.data!.exists) {
          final userData = snapshot.data!.data() as Map<String, dynamic>;
          username = userData['username'] ?? "Driver";
        }

        return FutureBuilder<File?>(
          future: context.read<ProfileService>().getProfilePicture(),
          builder: (context, profileSnapshot) {
            File? profileImage = profileSnapshot.data;
            bool isLoading = profileSnapshot.connectionState == ConnectionState.waiting;
            
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.green.shade500, Colors.green.shade700],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.shade300,
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  isLoading
                      ? Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.3),
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                          ),
                        )
                      : profileImage != null
                          ? Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                image: DecorationImage(
                                  image: FileImage(profileImage),
                                  fit: BoxFit.cover,
                                ),
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            )
                          : Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.2),
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                  
                  const SizedBox(width: 16),
                  
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Hello, $username!",
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Find your perfect parking spot",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isLoading ? "Getting location..." : "Ready to park",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLocationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "📍 Current Location",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _locationController,
          decoration: InputDecoration(
            hintText: "Enter your parking location",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            prefixIcon: const Icon(Icons.location_on, color: Colors.green),
            suffixIcon: IconButton(
              icon: const Icon(Icons.gps_fixed, color: Colors.green),
              onPressed: _getCurrentLocation,
            ),
            filled: true,
            fillColor: Colors.green.shade50,
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleNumberSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "🚗 Vehicle Number",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 8),
        
        if (_userVehicleNumbers.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Column(
              children: [
                const Icon(Icons.warning, color: Colors.orange, size: 40),
                const SizedBox(height: 8),
                const Text(
                  "No Vehicle Numbers Found",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Please add vehicle numbers in your profile first",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    // Navigate to profile screen
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ProfileScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text("Go to Profile"),
                ),
              ],
            ),
          )
        else
          DropdownButtonFormField<String>(
            value: _selectedVehicleNumber,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: const Icon(Icons.confirmation_number, color: Colors.green),
              filled: true,
              fillColor: Colors.green.shade50,
            ),
            items: _userVehicleNumbers.map((String number) {
              return DropdownMenuItem<String>(
                value: number,
                child: Text(
                  number,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
            onChanged: (String? newValue) {
              setState(() {
                _selectedVehicleNumber = newValue;
              });
            },
          ),
      ],
    );
  }

  Widget _buildVehicleTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "🚦 Vehicle Type",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: _vehicleTypes.map((vehicle) {
            bool isSelected = _selectedVehicleType == vehicle['type'];
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedVehicleType = vehicle['type'];
                });
              },
              child: Container(
                width: 100,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? vehicle['color'].withOpacity(0.2)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? vehicle['color'] : Colors.grey.shade300,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.shade200,
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      vehicle['image'],
                      style: const TextStyle(fontSize: 32),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      vehicle['label'],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: vehicle['color'],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _userVehicleNumbers.isEmpty ? null : _submitParkingRequest,
        style: ElevatedButton.styleFrom(
          backgroundColor: _userVehicleNumbers.isEmpty ? Colors.grey : Colors.green,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
        ),
        child: _userVehicleNumbers.isEmpty
            ? const Text(
                "Add Vehicle Numbers First",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.map, size: 24),
                  SizedBox(width: 12),
                  Text(
                    "Find Parking on Map",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildActiveParkingSection() {
    return StreamBuilder<DriverParking?>(
      stream: context.read<DriverParkingService>().getActiveParking(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError) {
          return _buildErrorWidget('Error loading active parking: ${snapshot.error}');
        }
        
        if (snapshot.hasData && snapshot.data != null) {
          final activeParking = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '🅿️ Active Parking',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 12),
              ParkingRequestCard(
                parking: activeParking,
                onCancel: () => _cancelParking(activeParking.id),
                onComplete: () => _completeParking(activeParking.id),
              ),
            ],
          );
        }
        
        return Container(); // No active parking
      },
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "⚡ Quick Actions",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _buildActionCard(
              "My Bookings",
              Icons.history,
              Colors.purple,
              () {
                _showMyBookings();
              },
            ),
            _buildActionCard(
              "Wallet",
              Icons.account_balance_wallet,
              Colors.green,
              () {
                // Navigate to wallet screen
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const WalletScreen()),
                );
              },
            ),
            _buildActionCard(
              "QR Code",
              Icons.qr_code_2,
              Colors.blue,
              () {
                // Navigate to QR code screen
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const QRScannerScreen()),
                );
              },
            ),
            _buildActionCard(
              "Profile",
              Icons.person,
              Colors.orange,
              () {
                // Navigate to profile screen
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProfileScreen()),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: color.withOpacity(0.1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorWidget(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error, color: Colors.red.shade600, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: Colors.red.shade800, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelParking(String parkingId) async {
    try {
      await context.read<DriverParkingService>().updateParkingStatus(parkingId, 'cancelled');
      _showSuccessSnackBar('Parking request cancelled');
    } catch (e) {
      _showErrorSnackBar('Failed to cancel: $e');
    }
  }

  Future<void> _completeParking(String parkingId) async {
    try {
      await context.read<DriverParkingService>().updateParkingStatus(parkingId, 'completed');
      _showSuccessSnackBar('Parking completed successfully!');
    } catch (e) {
      _showErrorSnackBar('Failed to complete: $e');
    }
  }

  void _showMyBookings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildBookingsBottomSheet(),
    );
  }

  Widget _buildBookingsBottomSheet() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 16, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '📋 My Bookings',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<List<DriverParking>>(
              stream: context.read<DriverParkingService>().getDriverParkingHistory(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, color: Colors.red, size: 50),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading bookings',
                          style: TextStyle(color: Colors.red.shade600),
                        ),
                      ],
                    ),
                  );
                }
                
                final parkingList = snapshot.data ?? [];
                
                if (parkingList.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: 60, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No parking history found',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Your parking sessions will appear here',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: parkingList.length,
                  itemBuilder: (context, index) {
                    final parking = parkingList[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ParkingRequestCard(parking: parking),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}