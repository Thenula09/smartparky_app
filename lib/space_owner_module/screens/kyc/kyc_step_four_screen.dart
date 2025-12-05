import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/kyc_image_service.dart';
import 'kyc_step_five_screen.dart';

class KycStepFourScreen extends StatefulWidget {
  final File livePhoto;
  final File nicPassportImage;
  final File bankStatementImage;
  final double locationLatitude;
  final double locationLongitude;

  const KycStepFourScreen({
    super.key,
    required this.livePhoto,
    required this.nicPassportImage,
    required this.bankStatementImage,
    required this.locationLatitude,
    required this.locationLongitude,
  });

  @override
  State<KycStepFourScreen> createState() => _KycStepFourScreenState();
}

class _KycStepFourScreenState extends State<KycStepFourScreen> {
  File? _ownershipProofImage;
  File? _spacePhoto;
  String _spaceType = '';
  final ImagePicker _picker = ImagePicker();
  final KycImageService _kycImageService = KycImageService();
  bool _isSaving = false;

  // Vehicle count controllers
  final TextEditingController _bikeCountController = TextEditingController();
  final TextEditingController _threeWheelCountController =
      TextEditingController();
  final TextEditingController _carCountController = TextEditingController();
  final TextEditingController _lorryCountController = TextEditingController();
  final TextEditingController _busCountController = TextEditingController();
  final TextEditingController _parkingSlotsController = TextEditingController();
  final TextEditingController _vehicleSlotDetailsController =
      TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();



  static const Color _primaryGreen = Color(0xFF38A752);

  @override
  void dispose() {
    _bikeCountController.dispose();
    _threeWheelCountController.dispose();
    _carCountController.dispose();
    _lorryCountController.dispose();
    _busCountController.dispose();
    _parkingSlotsController.dispose();
    _vehicleSlotDetailsController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickOwnershipProof() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
      );

      if (image != null) {
        setState(() {
          _ownershipProofImage = File(image.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  Future<void> _takeSpacePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
      );

      if (photo != null) {
        setState(() {
          _spacePhoto = File(photo.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error taking photo: $e')),
      );
    }
  }

  void _handleNext() async {
    if (_ownershipProofImage == null ||
        _spacePhoto == null ||
        _spaceType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload images and select space type'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Convert images to base64
      final ownershipProofBase64 = await _kycImageService.imageToBase64(
        _ownershipProofImage!,
        'ownership_proof.jpg',
      );

      final spacePhotoBase64 = await _kycImageService.imageToBase64(
        _spacePhoto!,
        'space_photo.jpg',
      );

      if (ownershipProofBase64 == null || spacePhotoBase64 == null) {
        throw Exception('Failed to encode images');
      }

      // Save to Firestore
      final success = await _kycImageService.saveKycStepData(
        stepData: {
          'ownershipProofImage': ownershipProofBase64,
          'spacePhoto': spacePhotoBase64,
          'spaceType': _spaceType,
          'bikeCount': _bikeCountController.text.isEmpty
              ? 0
              : int.parse(_bikeCountController.text),
          'threeWheelCount': _threeWheelCountController.text.isEmpty
              ? 0
              : int.parse(_threeWheelCountController.text),
          'carCount': _carCountController.text.isEmpty
              ? 0
              : int.parse(_carCountController.text),
          'lorryCount': _lorryCountController.text.isEmpty
              ? 0
              : int.parse(_lorryCountController.text),
          'busCount': _busCountController.text.isEmpty
              ? 0
              : int.parse(_busCountController.text),
          'totalSlots': _parkingSlotsController.text.isEmpty
              ? 0
              : int.parse(_parkingSlotsController.text),
          'vehicleSlotDetails': _vehicleSlotDetailsController.text,
          'description': _descriptionController.text,
          'completedAt': FieldValue.serverTimestamp(),
        },
        stepNumber: 4,
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      if (success) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => KycStepFiveScreen(
              livePhoto: widget.livePhoto,
              nicPassportImage: widget.nicPassportImage,
              bankStatementImage: widget.bankStatementImage,
              ownershipProofImage: _ownershipProofImage!,
              spacePhoto: _spacePhoto!,
              spaceType: _spaceType,
              locationLatitude: widget.locationLatitude,
              locationLongitude: widget.locationLongitude,
              bikeCount: _bikeCountController.text.isEmpty
                  ? 0
                  : int.parse(_bikeCountController.text),
              threeWheelCount: _threeWheelCountController.text.isEmpty
                  ? 0
                  : int.parse(_threeWheelCountController.text),
              carCount: _carCountController.text.isEmpty
                  ? 0
                  : int.parse(_carCountController.text),
              lorryCount: _lorryCountController.text.isEmpty
                  ? 0
                  : int.parse(_lorryCountController.text),
              busCount: _busCountController.text.isEmpty
                  ? 0
                  : int.parse(_busCountController.text),
              totalSlots: _parkingSlotsController.text.isEmpty
                  ? 0
                  : int.parse(_parkingSlotsController.text),
              vehicleSlotDetails: _vehicleSlotDetailsController.text,
              description: _descriptionController.text,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save data. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handleSkip() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => KycStepFiveScreen(
          livePhoto: widget.livePhoto,
          nicPassportImage: widget.nicPassportImage,
          bankStatementImage: widget.bankStatementImage,
          ownershipProofImage: null,
          spacePhoto: null,
          spaceType: '',
          locationLatitude: widget.locationLatitude,
          locationLongitude: widget.locationLongitude,
          bikeCount: 0,
          threeWheelCount: 0,
          carCount: 0,
          lorryCount: 0,
          busCount: 0,
          totalSlots: 0,
          vehicleSlotDetails: '',
          description: '',
        ),
      ),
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
                      'Space Verification',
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
                        _buildStepIndicator(4, true, false),
                        _buildStepLine(false),
                        _buildStepIndicator(5, false, false),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Step Title
                    const Text(
                      'Step 4',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: _primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Verify Your Parking Space',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Ownership Proof
                    const Text(
                      '01. Upload Ownership Proof Document:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    GestureDetector(
                      onTap: _pickOwnershipProof,
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(
                          color: _ownershipProofImage != null
                              ? Colors.transparent
                              : const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _primaryGreen.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: _ownershipProofImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Stack(
                                  children: [
                                    Image.file(
                                      _ownershipProofImage!,
                                      width: double.infinity,
                                      height: 150,
                                      fit: BoxFit.cover,
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  Colors.black.withOpacity(0.2),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                        child: IconButton(
                                          icon: const Icon(Icons.edit,
                                              color: _primaryGreen),
                                          onPressed: _pickOwnershipProof,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.upload_file,
                                      size: 40, color: _primaryGreen),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Tap to upload ownership document',
                                    style: TextStyle(
                                        fontSize: 14, color: Colors.grey),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Space Photo
                    const Text(
                      '02. Take a Photo of Your Space:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    GestureDetector(
                      onTap: _takeSpacePhoto,
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(
                          color: _spacePhoto != null
                              ? Colors.transparent
                              : const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _primaryGreen.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: _spacePhoto != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Stack(
                                  children: [
                                    Image.file(
                                      _spacePhoto!,
                                      width: double.infinity,
                                      height: 150,
                                      fit: BoxFit.cover,
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  Colors.black.withOpacity(0.2),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                        child: IconButton(
                                          icon: const Icon(Icons.edit,
                                              color: _primaryGreen),
                                          onPressed: _takeSpacePhoto,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.camera_alt,
                                      size: 40, color: _primaryGreen),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Tap to take space photo',
                                    style: TextStyle(
                                        fontSize: 14, color: Colors.grey),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Space Type Selection
                    const Text(
                      '03. Select Your Space Type:',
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
                          child: _buildSpaceTypeCard(
                            'Private Space',
                            Icons.home,
                            'private',
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildSpaceTypeCard(
                            'Rent Space',
                            Icons.store,
                            'rent',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Vehicle Capacity
                    const Text(
                      '04. How Many Vehicles Can Park:',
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
                          child: _buildVehicleCountField(
                            'Bikes',
                            Icons.two_wheeler,
                            _bikeCountController,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildVehicleCountField(
                            '3-Wheels',
                            Icons.electric_rickshaw,
                            _threeWheelCountController,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: _buildVehicleCountField(
                            'Cars',
                            Icons.directions_car,
                            _carCountController,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildVehicleCountField(
                            'Lorries',
                            Icons.local_shipping,
                            _lorryCountController,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    _buildVehicleCountField(
                      'Buses',
                      Icons.airport_shuttle,
                      _busCountController,
                    ),
                    const SizedBox(height: 24),

                    // Total Parking Slots
                    const Text(
                      '05. Total Parking Slots Available:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: _parkingSlotsController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'Enter total number of parking slots',
                        prefixIcon: const Icon(Icons.local_parking,
                            color: _primaryGreen),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: const BorderSide(
                            color: _primaryGreen,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

const SizedBox(height: 48),

                    // Next Button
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
                        onPressed: _isSaving ? null : _handleNext,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Next',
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

  Widget _buildSpaceTypeCard(String title, IconData icon, String type) {
    final isSelected = _spaceType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _spaceType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: isSelected ? _primaryGreen.withOpacity(0.2) : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isSelected ? _primaryGreen : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 40,
              color: isSelected ? _primaryGreen : Colors.grey,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? _primaryGreen : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleCountField(
      String label, IconData icon, TextEditingController controller) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _primaryGreen),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: _primaryGreen,
            width: 2,
          ),
        ),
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
