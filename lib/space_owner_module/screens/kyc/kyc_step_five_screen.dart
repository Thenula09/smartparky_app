import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../owner_home_screen.dart';

class KycStepFiveScreen extends StatefulWidget {
  final File livePhoto;
  final File nicPassportImage;
  final File bankStatementImage;
  final File? ownershipProofImage;
  final File? spacePhoto;
  final String spaceType;
  final double locationLatitude;
  final double locationLongitude;
  final int bikeCount;
  final int threeWheelCount;
  final int carCount;
  final int lorryCount;
  final int busCount;
  final int totalSlots;
  final String vehicleSlotDetails;
  final String description;

  const KycStepFiveScreen({
    super.key,
    required this.livePhoto,
    required this.nicPassportImage,
    required this.bankStatementImage,
    this.ownershipProofImage,
    this.spacePhoto,
    required this.spaceType,
    required this.locationLatitude,
    required this.locationLongitude,
    required this.bikeCount,
    required this.threeWheelCount,
    required this.carCount,
    required this.lorryCount,
    required this.busCount,
    required this.totalSlots,
    required this.vehicleSlotDetails,
    required this.description,
  });

  @override
  State<KycStepFiveScreen> createState() => _KycStepFiveScreenState();
}

class _KycStepFiveScreenState extends State<KycStepFiveScreen> {
  final List<File> _spaceImages = [];
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _lengthController = TextEditingController();
  final TextEditingController _widthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();

  final Map<String, bool> _vehicleTypes = {
    'Bike': false,
    'Three-Wheel': false,
    'Car': false,
    'Lorry': false,
    'Bus': false,
  };

  static const Color _primaryGreen = Color(0xFF38A752);
  bool _isSubmitting = false;
  bool _agreedToSafety = false;

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  Future<void> _pickSpaceImages() async {
    if (_spaceImages.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can upload maximum 5 images'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final List<XFile> images = await _picker.pickMultiImage();

      for (var image in images) {
        if (_spaceImages.length < 5) {
          setState(() {
            _spaceImages.add(File(image.path));
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking images: $e')),
      );
    }
  }

  void _removeImage(int index) {
    setState(() {
      _spaceImages.removeAt(index);
    });
  }

  bool _validateForm() {
    if (_spaceImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload at least one space image'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }

    if (_lengthController.text.isEmpty ||
        _widthController.text.isEmpty ||
        _heightController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all space dimensions'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }

    if (!_vehicleTypes.values.any((selected) => selected)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one vehicle type'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }

    if (!_agreedToSafety) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to safety responsibilities to continue'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }

    return true;
  }

  // Upload image to Firebase Storage
  Future<String?> _uploadImageToStorage(
    File imageFile,
    Reference storageRef,
    String imageName,
  ) async {
    try {
      print('📤 Uploading $imageName...');

      // Upload file with proper metadata
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
      );

      final uploadTask = storageRef.putFile(imageFile, metadata);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      print('✅ Uploaded $imageName successfully');
      return downloadUrl;
    } catch (e) {
      print('❌ Error uploading $imageName: $e');
      return null;
    }
  }

  void _handleSubmit() {
    if (!_validateForm()) return;

    _submitAllData();
  }

  Future<void> _submitAllData() async {
    setState(() {
      _isSubmitting = true;
    });

    // Get current Firebase user
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to continue.'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isSubmitting = false);
      return;
    }

    try {
      final uid = currentUser.uid;
      print('🔍 [KYC STEP 5] Starting submission for user: $uid');

      // Get user data from Firestore
      print('📥 [KYC STEP 5] Fetching user data...');
      final userDoc = await FirebaseFirestore.instance
          .collection('pending_owners')
          .doc(uid)
          .get();

      if (!userDoc.exists) {
        print('❌ [KYC STEP 5] User document not found');
        throw Exception('User data not found');
      }

      final userData = userDoc.data()!;
      print('✅ [KYC STEP 5] User data loaded: ${userData['fullName']}');
      ;

      // Prepare other KYC details
      final otherDetails = {
        'ownerName': userData['fullName'],
        'ownerEmail': userData['email'],
        'ownerPhone': userData['phoneNumber'] ?? '',
        'spaceType': widget.spaceType,
        'description': widget.description,
        'vehicleSlotDetails': widget.vehicleSlotDetails,
        'location': {
          'latitude': widget.locationLatitude,
          'longitude': widget.locationLongitude,
          'coordinates': GeoPoint(
            widget.locationLatitude,
            widget.locationLongitude,
          ),
        },
        'dimensions': {
          'length': _lengthController.text.trim(),
          'width': _widthController.text.trim(),
          'height': _heightController.text.trim(),
          'unit': 'feet',
        },
        'vehicleCategories': {
          'bike': {
            'enabled': widget.bikeCount > 0,
            'count': widget.bikeCount,
            'available': widget.bikeCount,
            'booked': 0,
            'slotIds': List.generate(
              widget.bikeCount,
              (index) =>
                  '${uid}_BIKE_${(index + 1).toString().padLeft(3, '0')}',
            ),
          },
          'threeWheel': {
            'enabled': widget.threeWheelCount > 0,
            'count': widget.threeWheelCount,
            'available': widget.threeWheelCount,
            'booked': 0,
            'slotIds': List.generate(
              widget.threeWheelCount,
              (index) =>
                  '${uid}_3WHEEL_${(index + 1).toString().padLeft(3, '0')}',
            ),
          },
          'car': {
            'enabled': widget.carCount > 0,
            'count': widget.carCount,
            'available': widget.carCount,
            'booked': 0,
            'slotIds': List.generate(
              widget.carCount,
              (index) => '${uid}_CAR_${(index + 1).toString().padLeft(3, '0')}',
            ),
          },
          'lorry': {
            'enabled': widget.lorryCount > 0,
            'count': widget.lorryCount,
            'available': widget.lorryCount,
            'booked': 0,
            'slotIds': List.generate(
              widget.lorryCount,
              (index) =>
                  '${uid}_LORRY_${(index + 1).toString().padLeft(3, '0')}',
            ),
          },
          'bus': {
            'enabled': widget.busCount > 0,
            'count': widget.busCount,
            'available': widget.busCount,
            'booked': 0,
            'slotIds': List.generate(
              widget.busCount,
              (index) => '${uid}_BUS_${(index + 1).toString().padLeft(3, '0')}',
            ),
          },
        },
        'slotSummary': {
          'totalSlots': widget.totalSlots,
          'availableSlots': widget.totalSlots,
          'bookedSlots': 0,
          'bikeSlots': widget.bikeCount,
          'threeWheelSlots': widget.threeWheelCount,
          'carSlots': widget.carCount,
          'lorrySlots': widget.lorryCount,
          'busSlots': widget.busCount,
        },
        'allowedVehicleTypes': _vehicleTypes.entries
            .where((e) => e.value)
            .map((e) => e.key.toLowerCase().replaceAll('-', ''))
            .toList(),
      };

      // Upload images to Firebase Storage
      print('📤 Uploading images to Firebase Storage...');

      final storageRef =
          FirebaseStorage.instance.ref().child('kyc_documents').child(uid);

      // Upload NIC/Passport image
      String? nicImageUrl;
      if (widget.nicPassportImage.path.isNotEmpty) {
        nicImageUrl = await _uploadImageToStorage(
          widget.nicPassportImage,
          storageRef.child('nic_front.jpg'),
          'NIC Front',
        );
      }

      // Upload live photo
      String? livePhotoUrl;
      if (widget.livePhoto.path.isNotEmpty) {
        livePhotoUrl = await _uploadImageToStorage(
          widget.livePhoto,
          storageRef.child('live_photo.jpg'),
          'Live Photo',
        );
      }

      // Upload bank statement
      String? bankStatementUrl;
      if (widget.bankStatementImage.path.isNotEmpty) {
        bankStatementUrl = await _uploadImageToStorage(
          widget.bankStatementImage,
          storageRef.child('bank_statement.jpg'),
          'Bank Statement',
        );
      }

      // Upload ownership proof (optional)
      String? ownershipProofUrl;
      if (widget.ownershipProofImage != null) {
        ownershipProofUrl = await _uploadImageToStorage(
          widget.ownershipProofImage!,
          storageRef.child('ownership_proof.jpg'),
          'Ownership Proof',
        );
      }

      // Upload space photo (optional)
      String? spacePhotoUrl;
      if (widget.spacePhoto != null) {
        spacePhotoUrl = await _uploadImageToStorage(
          widget.spacePhoto!,
          storageRef.child('space_photo.jpg'),
          'Space Photo',
        );
      }

      // Upload additional space images
      List<String> additionalSpaceImageUrls = [];
      if (_spaceImages.isNotEmpty) {
        for (int i = 0; i < _spaceImages.length; i++) {
          final url = await _uploadImageToStorage(
            _spaceImages[i],
            storageRef.child('space_image_$i.jpg'),
            'Space Image $i',
          );
          if (url != null) {
            additionalSpaceImageUrls.add(url);
          }
        }
      }

      print('✅ All images uploaded to Firebase Storage successfully');

      // Prepare complete KYC data with image URLs
      print('📦 [KYC STEP 5] Preparing KYC data...');
      final kycData = {
        'nicFrontImage': nicImageUrl,
        'livePhoto': livePhotoUrl,
        'bankStatementImage': bankStatementUrl,
        'ownershipProofImage': ownershipProofUrl,
        'spacePhoto': spacePhotoUrl,
        'additionalSpaceImages': additionalSpaceImageUrls,
        ...otherDetails,
      };
      print(
          '✅ [KYC STEP 5] KYC data prepared with ${kycData.keys.length} fields');

      // Update pending_owners document with KYC data in Firestore
      // Use set with merge to create if doesn't exist
      print('💾 [KYC STEP 5] Saving to Firestore...');
      await FirebaseFirestore.instance
          .collection('pending_owners')
          .doc(uid)
          .set({
        'kycData': kycData,
        'status': 'kyc_submitted',
        'kycStatus': 'pending',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      print('✅ [KYC STEP 5] Data saved to pending_owners');

      // Create notification for admin
      print('🔔 [KYC STEP 5] Creating admin notification...');
      await FirebaseFirestore.instance.collection('admin_notifications').add({
        'type': 'new_kyc_submission',
        'ownerUid': uid,
        'ownerName': userData['fullName'],
        'title': 'New KYC Submission',
        'message':
            '${userData['fullName']} has submitted KYC documents for verification',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ KYC data saved to Firestore successfully');
      print('🎉 [KYC STEP 5] Submission complete!');

      setState(() {
        _isSubmitting = false;
      });

      _showSuccessPopup();
    } catch (e, stackTrace) {
      print('❌ [KYC STEP 5] Error occurred: $e');
      print('📍 [KYC STEP 5] Stack trace: $stackTrace');

      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });

      // Show detailed error
      String errorMessage = 'Failed to submit KYC';
      if (e.toString().contains('permission-denied')) {
        errorMessage = 'Permission denied. Please check your account.';
      } else if (e.toString().contains('network')) {
        errorMessage = 'Network error. Please check your connection.';
      } else if (e.toString().contains('upload')) {
        errorMessage = 'Image upload failed. Please try again.';
      } else {
        errorMessage = 'Error: ${e.toString()}';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: () {
              _submitAllData();
            },
          ),
        ),
      );
    }
  }

  void _showSuccessPopup() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return TweenAnimationBuilder(
          duration: const Duration(milliseconds: 500),
          tween: Tween<double>(begin: 0.0, end: 1.0),
          builder: (context, double value, child) {
            return Transform.scale(
              scale: value,
              child: Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF11998E),
                        Color(0xFF38EF7D),
                        Color(0xFF34C759),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Success Icon with animation
                      TweenAnimationBuilder(
                        duration: const Duration(milliseconds: 800),
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        builder: (context, double iconValue, child) {
                          return Transform.scale(
                            scale: iconValue,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withOpacity(0.5),
                                    blurRadius: 20,
                                    spreadRadius: 5,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.check_circle,
                                color: Color(0xFF34C759),
                                size: 80,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      // Success Title
                      const Text(
                        'Success! 🎉',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Success Message
                      const Text(
                        'Your KYC verification has been completed successfully!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 8),

                      const Text(
                        'You can now start managing your parking spaces.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    // Auto dismiss after 3 seconds and navigate to home
    Future.delayed(const Duration(seconds: 3), () {
      Navigator.of(context).pop(); // Close dialog
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const OwnerHomeScreen(),
        ),
        (route) => false,
      );
    });
  }

  void _handleSkip() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const OwnerHomeScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        height: screenHeight,
        width: screenWidth,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF11998E),
              Color(0xFF38EF7D),
              Color(0xFF34C759),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.06,
              vertical: screenHeight * 0.02,
            ),
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 40,
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(screenWidth * 0.06),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                    BoxShadow(
                      color: const Color(0xFF34C759).withOpacity(0.2),
                      blurRadius: 20,
                      spreadRadius: -5,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Back button and Skip
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _handleSkip,
                          child: const Text(
                            'Skip',
                            style: TextStyle(
                              color: _primaryGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Title
                    const Text(
                      'Space Details',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Step Indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildStepIndicator(1, true, true),
                        _buildStepLine(true),
                        _buildStepIndicator(2, true, true),
                        _buildStepLine(true),
                        _buildStepIndicator(3, true, true),
                        _buildStepLine(true),
                        _buildStepIndicator(4, true, true),
                        _buildStepLine(true),
                        _buildStepIndicator(5, true, false),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Step Title
                    const Text(
                      'Step 5',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: _primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Complete Space Information',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Upload 5 Images
                    const Text(
                      '01. Upload Space Images (Up to 5):',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Image Grid
                    if (_spaceImages.isNotEmpty)
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          ..._spaceImages.asMap().entries.map((entry) {
                            return _buildImageCard(entry.value, entry.key);
                          }),
                          if (_spaceImages.length < 5) _buildAddImageCard(),
                        ],
                      )
                    else
                      _buildAddImageCard(),

                    const SizedBox(height: 32),

                    // Vehicle Types
                    const Text(
                      '02. Which Vehicles Can Park in Your Space:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _vehicleTypes.keys.map((vehicle) {
                        return _buildVehicleChip(vehicle);
                      }).toList(),
                    ),
                    const SizedBox(height: 32),

                    // Space Dimensions
                    const Text(
                      '03. Space Dimensions (in feet):',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _lengthController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Length',
                              hintText: 'ft',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: _primaryGreen,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _widthController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Width',
                              hintText: 'ft',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: _primaryGreen,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _heightController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Height',
                              hintText: 'ft',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: _primaryGreen,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Safety Agreement Section
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _primaryGreen.withOpacity(0.1),
                            Colors.blue.withOpacity(0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: _agreedToSafety
                              ? _primaryGreen
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.security,
                                color: _primaryGreen,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Safety & Responsibility Agreement',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: CheckboxListTile(
                              value: _agreedToSafety,
                              onChanged: (value) {
                                setState(() {
                                  _agreedToSafety = value ?? false;
                                });
                              },
                              title: const Text(
                                'I Agree / මම එකඟ වෙමි',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: _primaryGreen,
                                ),
                              ),
                              subtitle: const Text(
                                'I accept full responsibility for vehicle safety and security',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              activeColor: _primaryGreen,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),

                        ],
                      ),
                    ),
                    const SizedBox(height: 48),

                    // Submit Button
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF11998E),
                            Color(0xFF38EF7D),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF34C759).withOpacity(0.4),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _handleSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Text(
                                'Complete KYC Verification',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddImageCard() {
    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 300),
      tween: Tween<double>(begin: 0.95, end: 1.0),
      builder: (context, double scale, child) {
        return Transform.scale(
          scale: scale,
          child: GestureDetector(
            onTap: _pickSpaceImages,
            child: Container(
              width: (MediaQuery.of(context).size.width - 100) / 3,
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFFE8F5E9),
                    _primaryGreen.withOpacity(0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: _primaryGreen.withOpacity(0.3),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _primaryGreen.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate,
                      color: _primaryGreen, size: 30),
                  const SizedBox(height: 4),
                  Text(
                    'Add Photo',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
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

  Widget _buildImageCard(File image, int index) {
    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 400),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (context, double opacity, child) {
        return Opacity(
          opacity: opacity,
          child: Stack(
            children: [
              Container(
                width: (MediaQuery.of(context).size.width - 100) / 3,
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: _primaryGreen.withOpacity(0.3),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.file(
                    image,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: () => _removeImage(index),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withOpacity(0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(4),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVehicleChip(String vehicle) {
    final isSelected = _vehicleTypes[vehicle] ?? false;

    // Map vehicle types to icons
    IconData getVehicleIcon(String type) {
      switch (type) {
        case 'Bike':
          return Icons.two_wheeler;
        case 'Three-Wheel':
          return Icons.electric_rickshaw;
        case 'Car':
          return Icons.directions_car;
        case 'Lorry':
          return Icons.local_shipping;
        case 'Bus':
          return Icons.airport_shuttle;
        default:
          return Icons.local_parking;
      }
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: FilterChip(
        avatar: Icon(
          getVehicleIcon(vehicle),
          size: 20,
          color: isSelected ? _primaryGreen : Colors.grey.shade600,
        ),
        label: Text(vehicle),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _vehicleTypes[vehicle] = selected;
          });
        },
        selectedColor: _primaryGreen.withOpacity(0.3),
        checkmarkColor: _primaryGreen,
        backgroundColor: Colors.grey.shade100,
        labelStyle: TextStyle(
          color: isSelected ? _primaryGreen : Colors.grey.shade700,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
        side: BorderSide(
          color: isSelected ? _primaryGreen : Colors.grey.shade300,
          width: 1.5,
        ),
        elevation: isSelected ? 4 : 0,
        shadowColor: _primaryGreen.withOpacity(0.3),
      ),
    );
  }

  Widget _buildStepIndicator(int step, bool isActive, bool isCompleted) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCompleted
            ? _primaryGreen
            : isActive
                ? _primaryGreen
                : Colors.grey.shade300,
        border: Border.all(
          color: isCompleted || isActive ? _primaryGreen : Colors.grey.shade400,
          width: 2,
        ),
      ),
      child: Center(
        child: isCompleted
            ? const Icon(Icons.check, color: Colors.white, size: 16)
            : Text(
                '$step',
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.grey.shade600,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
      ),
    );
  }

  Widget _buildStepLine(bool isCompleted) {
    return Container(
      width: 24,
      height: 2,
      color: isCompleted ? _primaryGreen : Colors.grey.shade300,
    );
  }

  Widget _buildSafetyPoint(
    String emoji,
    String titleEn,
    String titleSi,
    String descEn,
    String descSi,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          emoji,
          style: const TextStyle(fontSize: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$titleEn / $titleSi',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                descEn,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                descSi,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
