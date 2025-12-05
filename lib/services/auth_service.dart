import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/dashboard_screen.dart'; 

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Onboarding methods
  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);
    notifyListeners();
  }

  Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('onboarding_completed') ?? false;
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String username,
    required BuildContext context,
  }) async {
    try {
      print('🔄 [AUTH] Starting sign up for: $email');
      
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        print('✅ [AUTH] User created with UID: ${user.uid}');
        
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'email': email,
          'username': username,
          'createdAt': FieldValue.serverTimestamp(),
          'vehicleNumbers': [],
        });

        // Create initial wallet for the user
        await _firestore.collection('driver_wallets').doc(user.uid).set({
          'balance': 0.0,
          'currency': 'LKR',
          'createdAt': FieldValue.serverTimestamp(),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        
        print('✅ [AUTH] User data saved to Firestore');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration Successful!'),
          backgroundColor: Colors.green,
        ),
      );
      
      _navigateToDashboard(context);
      
    } on FirebaseAuthException catch (e) {
      print('❌ [AUTH] Sign up error: ${e.code} - ${e.message}');
      
      String errorMessage = 'Registration failed';
      
      if (e.code == 'weak-password') {
        errorMessage = 'Password is too weak';
      } else if (e.code == 'email-already-in-use') {
        errorMessage = 'Email is already in use';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email address';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      print('❌ [AUTH] Unexpected sign up error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    try {
      print('🔄 [AUTH] Attempting sign in for: $email');
      
      await _auth.signInWithEmailAndPassword(
        email: email, 
        password: password
      );
      
      print('✅ [AUTH] Sign in successful for: $email');
      notifyListeners();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Login Successful!'),
          backgroundColor: Colors.green,
        ),
      );
      
      _navigateToDashboard(context);
      
    } on FirebaseAuthException catch (e) {
      print('❌ [AUTH] Sign in error: ${e.code} - ${e.message}');
      
      String errorMessage = 'Login failed';
      
      if (e.code == 'user-not-found') {
        errorMessage = 'User not found';
      } else if (e.code == 'wrong-password') {
        errorMessage = 'Wrong password';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email address';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'This account has been disabled';
      } else if (e.code == 'too-many-requests') {
        errorMessage = 'Too many attempts. Try again later';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      print('❌ [AUTH] Unexpected sign in error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _navigateToDashboard(BuildContext context) {
    Future.microtask(() {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const DriverDashboardScreen()),
        (Route<dynamic> route) => false,
      );
    });
  }

  Future<void> resetPassword({
    required String email,
    required BuildContext context,
  }) async {
    try {
      print('🔄 [AUTH] Attempting to send password reset email to: $email');
      
      // Validate email format first
      if (!_isValidEmail(email)) {
        throw FirebaseAuthException(
          code: 'invalid-email',
          message: 'The email address is badly formatted',
        );
      }
      
      // Check if user exists in Firebase Auth
      final methods = await _auth.fetchSignInMethodsForEmail(email);
      print('📧 [AUTH] Sign-in methods for $email: $methods');
      
      if (methods.isEmpty) {
        throw FirebaseAuthException(
          code: 'user-not-found', 
          message: 'No user found with this email address'
        );
      }
      
      // 🔥 FIXED: Simple reset email without custom domain issues
      await _auth.sendPasswordResetEmail(email: email);
      
      print('✅ [AUTH] Password reset email sent successfully to: $email');
      
      // Show success dialog
      _showResetSuccessDialog(context);
      
    } on FirebaseAuthException catch (e) {
      print('❌ [AUTH] Firebase error during password reset: ${e.code} - ${e.message}');
      
      String errorMessage = 'Failed to send reset email';
      
      if (e.code == 'user-not-found') {
        errorMessage = 'No user found with this email address. Please check the email or sign up first.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Invalid email address format. Please enter a valid email.';
      } else if (e.code == 'network-request-failed') {
        errorMessage = 'Network error. Please check your internet connection and try again.';
      } else if (e.code == 'too-many-requests') {
        errorMessage = 'Too many attempts. Please try again in a few minutes.';
      } else {
        errorMessage = 'Error: ${e.message}';
      }

      _showErrorDialog(context, 'Reset Failed', errorMessage);
    } catch (e) {
      print('❌ [AUTH] Unexpected error during password reset: $e');
      _showErrorDialog(context, 'Reset Failed', 'Unexpected error: $e');
    }
  }

  // Helper method to show reset success dialog
  void _showResetSuccessDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 30),
              SizedBox(width: 10),
              Text("Reset Link Sent"),
            ],
          ),
          content: const SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Password reset link has been sent to your email."),
                SizedBox(height: 15),
                Text(
                  "Important Instructions:",
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                ),
                SizedBox(height: 8),
                Text("• Check your inbox AND spam folder"),
                Text("• Link expires in 1 hour"),
                Text("• Click the link to reset your password"),
                Text("• Use Chrome browser if link doesn't open"),
                SizedBox(height: 10),
                Text(
                  "If you don't see the email:",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text("1. Wait 2-3 minutes"),
                Text("2. Check spam/junk folder carefully"),
                Text("3. Try again with correct email address"),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Go back to login
              },
              child: const Text("OK", style: TextStyle(color: Colors.green)),
            ),
          ],
        );
      },
    );
  }

  // Helper method to show error dialog
  void _showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.error, color: Colors.red, size: 30),
              const SizedBox(width: 10),
              Text(title),
            ],
          ),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }

  // Helper method to validate email format
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  // Additional method to check if email exists
  Future<bool> checkEmailExists(String email) async {
    try {
      final methods = await _auth.fetchSignInMethodsForEmail(email);
      return methods.isNotEmpty;
    } catch (e) {
      print('❌ [AUTH] Error checking email existence: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    try {
      print('🔄 [AUTH] Signing out user: ${_auth.currentUser?.email}');
      await _auth.signOut();
      notifyListeners();
      print('✅ [AUTH] User signed out successfully');
    } catch (e) {
      print('❌ [AUTH] Error during sign out: $e');
      rethrow;
    }
  }

  User? get currentUser => _auth.currentUser;
}