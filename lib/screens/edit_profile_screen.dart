// screens/edit_profile_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/profile_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _usernameController;
  late TextEditingController _phoneController;
  late TextEditingController _newVehicleController;
  
  Map<String, dynamic>? _currentUserData;
  bool _isLoading = false;
  bool _isSaving = false;
  File? _selectedImage;
  File? _currentProfileImage;
  bool _isUploadingImage = false;

  List<String> _vehicleNumbers = [];

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _phoneController = TextEditingController();
    _newVehicleController = TextEditingController();
    _loadUserData();
  }

  void _loadUserData() async {
    setState(() => _isLoading = true);
    
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
          
      if (doc.exists) {
        setState(() {
          _currentUserData = doc.data()!;
          _usernameController.text = _currentUserData!['username'] ?? '';
          _phoneController.text = _currentUserData!['phoneNumber'] ?? '';
          
          final List<dynamic> numbers = _currentUserData!['vehicleNumbers'] ?? [];
          _vehicleNumbers = numbers.cast<String>();
        });
      }

      final profileService = context.read<ProfileService>();
      final profileImage = await profileService.getProfilePicture();
      if (profileImage != null) {
        setState(() {
          _currentProfileImage = profileImage;
        });
      }
    }
    
    setState(() => _isLoading = false);
  }

  void _addVehicleNumber() {
    final vehicleNumber = _newVehicleController.text.trim().toUpperCase();
    if (vehicleNumber.isNotEmpty && !_vehicleNumbers.contains(vehicleNumber)) {
      setState(() {
        _vehicleNumbers.add(vehicleNumber);
        _newVehicleController.clear();
      });
    }
  }

  void _removeVehicleNumber(String vehicleNumber) {
    setState(() {
      _vehicleNumbers.remove(vehicleNumber);
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    _newVehicleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Edit Profile"),
        backgroundColor: const Color(0xFF008000),
        foregroundColor: Colors.white,
        elevation: 0,
       
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildEditForm(),
    );
  }

  Widget _buildEditForm() {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildProfilePictureSection(),
            const SizedBox(height: 24),
            
            TextFormField(
              initialValue: email,
              decoration: const InputDecoration(
                labelText: "Email",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email),
                filled: true,
                fillColor: Colors.white,
              ),
              readOnly: true,
              style: TextStyle(color: Colors.green.shade600),
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _usernameController,
              decoration: const InputDecoration(
                labelText: "Username",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
                hintText: "Enter your username",
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your username';
                }
                if (value.length < 3) {
                  return 'Username must be at least 3 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: "Phone Number",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
                hintText: "Enter your phone number",
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            
            _buildVehicleNumbersSection(),
            const SizedBox(height: 32),
            
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isUploadingImage ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF008000),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isSaving || _isUploadingImage
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        "Save Changes",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfilePictureSection() {
    final username = _usernameController.text;
    final initial = username.isNotEmpty ? username[0].toUpperCase() : 'U';

    return Column(
      children: [
        Stack(
          children: [
            _isUploadingImage
                ? Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey.shade300,
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
                : _selectedImage != null
                    ? Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          image: DecorationImage(
                            image: FileImage(_selectedImage!),
                            fit: BoxFit.cover,
                          ),
                          border: Border.all(color: Colors.green.shade300, width: 3),
                        ),
                      )
                    : _currentProfileImage != null
                        ? Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              image: DecorationImage(
                                image: FileImage(_currentProfileImage!),
                                fit: BoxFit.cover,
                              ),
                              border: Border.all(color: Colors.green.shade300, width: 3),
                            ),
                          )
                        : Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.green,
                              border: Border.all(color: Colors.green.shade300, width: 3),
                            ),
                            child: Center(
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
            
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.green.shade700,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: PopupMenuButton<String>(
                  icon: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                  onSelected: (value) async {
                    if (value == 'camera') {
                      await _takePhotoWithCamera();
                    } else if (value == 'gallery') {
                      await _pickImageFromGallery();
                    } else if (value == 'remove' && (_currentProfileImage != null || _selectedImage != null)) {
                      await _removeProfilePicture();
                    }
                  },
                  itemBuilder: (BuildContext context) => [
                    const PopupMenuItem<String>(
                      value: 'camera',
                      child: Row(
                        children: [
                          Icon(Icons.camera_alt, size: 20),
                          SizedBox(width: 8),
                          Text('Take Photo'),
                        ],
                      ),
                    ),
                    const PopupMenuItem<String>(
                      value: 'gallery',
                      child: Row(
                        children: [
                          Icon(Icons.photo_library, size: 20),
                          SizedBox(width: 8),
                          Text('Choose from Gallery'),
                        ],
                      ),
                    ),
                    if (_currentProfileImage != null || _selectedImage != null)
                      const PopupMenuItem<String>(
                        value: 'remove',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 20, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Remove Photo', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _selectedImage != null ? 'New photo selected' : 
          _currentProfileImage != null ? 'Profile photo set' : 'Add profile photo',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleNumbersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Vehicle Numbers",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _newVehicleController,
                decoration: const InputDecoration(
                  labelText: "Add New Vehicle Number",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.confirmation_number),
                  hintText: "e.g., ABC-1234",
                ),
                textCapitalization: TextCapitalization.characters,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              height: 56,
              child: ElevatedButton(
                onPressed: _addVehicleNumber,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Icon(Icons.add),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        
        if (_vehicleNumbers.isNotEmpty) ...[
          const Text(
            "Your Vehicle Numbers:",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _vehicleNumbers.map((number) {
              return Chip(
                label: Text(number),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () => _removeVehicleNumber(number),
                backgroundColor: Colors.blue.shade50,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: Colors.blue.shade800,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final File? image = await context.read<ProfileService>().pickImageFromGallery(context);
      if (image != null) {
        setState(() {
          _selectedImage = image;
        });
      }
    } catch (e) {
      print('Error picking image from gallery: $e');
    }
  }

  Future<void> _takePhotoWithCamera() async {
    try {
      final File? image = await context.read<ProfileService>().takePhotoWithCamera(context);
      if (image != null) {
        setState(() {
          _selectedImage = image;
        });
      }
    } catch (e) {
      print('Error taking photo with camera: $e');
    }
  }

  Future<void> _removeProfilePicture() async {
    try {
      setState(() {
        _selectedImage = null;
        _currentProfileImage = null;
      });
      
      await context.read<ProfileService>().removeProfilePicture();
      _showSuccessSnackBar('Profile picture removed');
    } catch (e) {
      _showErrorSnackBar('Failed to remove profile picture: $e');
    }
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);
      
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          if (_selectedImage != null) {
            setState(() => _isUploadingImage = true);
            await context.read<ProfileService>().updateProfilePicture(_selectedImage!, context);
            setState(() => _isUploadingImage = false);
          }

          await context.read<ProfileService>().updateUserProfile(
            userId: user.uid,
            username: _usernameController.text.trim(),
            phoneNumber: _phoneController.text.trim().isEmpty 
                ? null 
                : _phoneController.text.trim(),
            vehicleNumbers: _vehicleNumbers,
          );
          
          if (mounted) {
            _showSuccessSnackBar('Profile updated successfully!');
            Navigator.pop(context);
          }
        }
      } catch (e) {
        if (mounted) {
          _showErrorSnackBar('Failed to update profile: $e');
        }
      } finally {
        setState(() {
          _isSaving = false;
          _isUploadingImage = false;
        });
      }
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}