import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/kyc_image_service.dart';
import 'kyc_step_three_screen.dart';

class KycStepTwoScreen extends StatefulWidget {
  final File livePhoto;

  const KycStepTwoScreen({
    super.key,
    required this.livePhoto,
  });

  @override
  State<KycStepTwoScreen> createState() => _KycStepTwoScreenState();
}

class _KycStepTwoScreenState extends State<KycStepTwoScreen> {
  File? _nicPassportImage;
  final ImagePicker _picker = ImagePicker();
  final KycImageService _kycImageService = KycImageService();
  bool _isSaving = false;

  static const Color _primaryGreen = Color(0xFF38A752);

  Future<void> _pickNicPassportImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
      );

      if (image != null) {
        setState(() {
          _nicPassportImage = File(image.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  void _handleNext() async {
    if (_nicPassportImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Please upload your NIC/Passport image for identity proof'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Convert image to base64
      final nicImageBase64 = await _kycImageService.imageToBase64(
        _nicPassportImage!,
        'nic_passport.jpg',
      );

      if (nicImageBase64 == null) {
        throw Exception('Failed to encode image');
      }

      // Save to Firestore
      final success = await _kycImageService.saveKycStepData(
        stepData: {
          'nicPassportImage': nicImageBase64,
          'completedAt': FieldValue.serverTimestamp(),
        },
        stepNumber: 2,
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      if (success) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => KycStepThreeScreen(
              livePhoto: widget.livePhoto,
              nicPassportImage: _nicPassportImage!,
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
        builder: (_) => KycStepThreeScreen(
          livePhoto: widget.livePhoto,
          nicPassportImage: File(''),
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
                      'KYC Verification',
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
                        _buildStepIndicator(2, true, false),
                        _buildStepLine(false),
                        _buildStepIndicator(3, false, false),
                        _buildStepLine(false),
                        _buildStepIndicator(4, false, false),
                        _buildStepLine(false),
                        _buildStepIndicator(5, false, false),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Step Title
                    const Text(
                      'Step 2',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: _primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Identity Verification',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Instruction
                    const Text(
                      '02. Add Your NIC/Passport Image for Identity Proof:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Image Upload Area
                    GestureDetector(
                      onTap: _pickNicPassportImage,
                      child: Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: _nicPassportImage != null
                              ? Colors.transparent
                              : const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _primaryGreen.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: _nicPassportImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Stack(
                                  children: [
                                    Image.file(
                                      _nicPassportImage!,
                                      width: double.infinity,
                                      height: 200,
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
                                          onPressed: _pickNicPassportImage,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: _primaryGreen.withOpacity(0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.badge_outlined,
                                      size: 40,
                                      color: _primaryGreen,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Tap to upload NIC/Passport',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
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
}
