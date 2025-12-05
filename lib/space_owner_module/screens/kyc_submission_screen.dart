import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/space_owner_auth_service.dart';
import '../services/storage_service.dart';

class KYCSubmissionScreen extends StatefulWidget {
  const KYCSubmissionScreen({super.key});

  @override
  State<KYCSubmissionScreen> createState() => _KYCSubmissionScreenState();
}

class _KYCSubmissionScreenState extends State<KYCSubmissionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nicNumberController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _accountHolderController = TextEditingController();
  final _branchCodeController = TextEditingController();

  File? _nicFrontImage;
  File? _nicBackImage;
  bool _isLoading = false;
  double _uploadProgress = 0.0;

  final ImagePicker _picker = ImagePicker();
  late StorageService _storageService;

  final List<String> _sriLankanBanks = [
    'Bank of Ceylon',
    'People\'s Bank',
    'Commercial Bank',
    'Hatton National Bank',
    'Sampath Bank',
    'Nations Trust Bank',
    'DFCC Bank',
    'Union Bank',
    'Seylan Bank',
    'Pan Asia Bank',
    'Amana Bank',
    'Cargills Bank',
  ];

  String? _selectedBank;

  @override
  void initState() {
    super.initState();
    _storageService = StorageService();
  }

  @override
  void dispose() {
    _nicNumberController.dispose();
    _accountNumberController.dispose();
    _accountHolderController.dispose();
    _branchCodeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isFront) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          if (isFront) {
            _nicFrontImage = File(pickedFile.path);
          } else {
            _nicBackImage = File(pickedFile.path);
          }
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick image: ${e.toString()}');
    }
  }

  Future<void> _submitKYC() async {
    if (!_formKey.currentState!.validate()) return;

    if (_nicFrontImage == null || _nicBackImage == null) {
      _showErrorSnackBar('Please upload both NIC front and back images');
      return;
    }

    if (_selectedBank == null) {
      _showErrorSnackBar('Please select a bank');
      return;
    }

    setState(() {
      _isLoading = true;
      _uploadProgress = 0.0;
    });

    try {
      final authService = context.read<SpaceOwnerAuthService>();
      final userId = authService.currentUser?.uid;

      if (userId == null) {
        throw Exception('User not logged in');
      }

      // Upload NIC front image
      setState(() => _uploadProgress = 0.3);
      final nicFrontUrl = await _storageService.uploadNICFront(
        userId,
        _nicFrontImage!,
      );

      if (nicFrontUrl == null) {
        throw Exception('Failed to upload NIC front image');
      }

      // Upload NIC back image
      setState(() => _uploadProgress = 0.6);
      final nicBackUrl = await _storageService.uploadNICBack(
        userId,
        _nicBackImage!,
      );

      if (nicBackUrl == null) {
        throw Exception('Failed to upload NIC back image');
      }

      // Submit KYC to Firestore
      setState(() => _uploadProgress = 0.9);
      final kycData = {
        'nicNumber': _nicNumberController.text.trim(),
        'nicFrontImageUrl': nicFrontUrl,
        'nicBackImageUrl': nicBackUrl,
        'bankName': _selectedBank!,
        'accountNumber': _accountNumberController.text.trim(),
        'accountHolderName': _accountHolderController.text.trim(),
        'branchCode': _branchCodeController.text.trim(),
        'submittedAt': FieldValue.serverTimestamp(),
      };

      final result = await authService.submitKYC(kycData);

      if (!mounted) return;

      if (result['success'] == true) {
        _showSuccessSnackBar('KYC submitted successfully! ✅');
        Navigator.of(context).pop();
      } else {
        _showErrorSnackBar(result['message'] ?? 'KYC submission failed');
      }
    } catch (e) {
      _showErrorSnackBar('An error occurred: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade400,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF34C759),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('KYC Verification'),
        backgroundColor: const Color(0xFF11998E),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF11998E)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Color(0xFF11998E)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Complete KYC verification to start receiving payments',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // NIC Section
              const Text(
                'National Identity Card',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF11998E),
                ),
              ),
              const SizedBox(height: 16),

              // NIC Number
              _buildTextField(
                controller: _nicNumberController,
                label: 'NIC Number',
                icon: Icons.badge_outlined,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your NIC number';
                  }
                  if (!RegExp(r'^\d{9}[vVxX]$|^\d{12}$').hasMatch(value)) {
                    return 'Please enter a valid NIC number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // NIC Images
              Row(
                children: [
                  Expanded(
                    child: _buildImagePicker(
                      label: 'NIC Front',
                      image: _nicFrontImage,
                      onTap: () => _pickImage(true),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildImagePicker(
                      label: 'NIC Back',
                      image: _nicBackImage,
                      onTap: () => _pickImage(false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Bank Details Section
              const Text(
                'Bank Account Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF11998E),
                ),
              ),
              const SizedBox(height: 16),

              // Bank Name Dropdown
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Bank Name',
                  prefixIcon: const Icon(Icons.account_balance, color: Color(0xFF11998E)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                value: _selectedBank,
                items: _sriLankanBanks.map((bank) {
                  return DropdownMenuItem(
                    value: bank,
                    child: Text(bank),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedBank = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a bank';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Account Holder Name
              _buildTextField(
                controller: _accountHolderController,
                label: 'Account Holder Name',
                icon: Icons.person_outline,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter account holder name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Account Number
              _buildTextField(
                controller: _accountNumberController,
                label: 'Account Number',
                icon: Icons.numbers,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter account number';
                  }
                  if (value.length < 8) {
                    return 'Please enter a valid account number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Branch Code
              _buildTextField(
                controller: _branchCodeController,
                label: 'Branch Code',
                icon: Icons.store_outlined,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter branch code';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitKYC,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF11998E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Uploading ${(_uploadProgress * 100).toInt()}%',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        )
                      : const Text(
                          'Submit KYC',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF11998E)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildImagePicker({
    required String label,
    required File? image,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          border: Border.all(
            color: image != null ? const Color(0xFF11998E) : Colors.grey,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: image != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(image, fit: BoxFit.cover),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  Text(label, style: TextStyle(color: Colors.grey.shade600)),
                ],
              ),
      ),
    );
  }
}