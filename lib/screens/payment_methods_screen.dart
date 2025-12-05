// screens/payment_methods_screen.dart 
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/driver_booking_service.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  final List<Map<String, dynamic>> _paymentMethods = [
    {
      'id': 'card',
      'name': 'Credit/Debit Card',
      'icon': Icons.credit_card,
      'color': Colors.green,
      'description': 'Add your credit or debit card for faster payments',
    },
    {
      'id': 'online',
      'name': 'Online Banking',
      'icon': Icons.payment,
      'color': Colors.green,
      'description': 'Connect your bank account for secure payments',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Methods'),
        backgroundColor: const Color(0xFF008000),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose your preferred payment method',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 20),
            
            // Payment Methods List
            Column(
              children: _paymentMethods.map((method) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: method['color'].withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(method['icon'], color: method['color']),
                    ),
                    title: Text(
                      method['name'],
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(method['description']),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      _handlePaymentMethodSelection(method['id']);
                    },
                  ),
                );
              }).toList(),
            ),
            
            const SizedBox(height: 30),
            
            // Saved Cards Section
            _buildSavedCardsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedCardsSection() {
    final user = _auth.currentUser;
    
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('saved_cards')
          .where('userId', isEqualTo: user?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildNoCardsMessage();
        }

        final cards = snapshot.data!.docs;
        return Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saved Cards',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Column(
                  children: cards.map((doc) {
                    final card = doc.data() as Map<String, dynamic>;
                    return _buildSavedCardItem(card, doc.id);
                  }).toList(),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    _showAddCardDialog();
                  },
                  style: ElevatedButton.styleFrom(
                   backgroundColor: const Color(0xFF008000),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Add New Card'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSavedCardItem(Map<String, dynamic> card, String cardId) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.grey.shade50,
      child: ListTile(
        leading: const Icon(Icons.credit_card, color: Colors.green),
        title: Text(
          '${card['cardType']} •••• ${card['last4']}',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text('Expires ${card['expiry']}'),
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: () => _deleteCard(cardId),
        ),
      ),
    );
  }

  Widget _buildNoCardsMessage() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Saved Cards',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  const Icon(Icons.credit_card_off, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text(
                    'No cards saved',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add a card for faster checkout',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      _showAddCardDialog();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF008000),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Add Card'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handlePaymentMethodSelection(String methodId) {
    switch (methodId) {
      case 'card':
        _showAddCardDialog();
        break;
      case 'online':
        _showOnlineBankingInfo();
        break;
      
    }
  }

  void _showAddCardDialog() {
    showDialog(
      context: context,
      builder: (context) => AddCardDialog(onCardSaved: () {
        setState(() {}); // Refresh the UI
      }),
    );
  }

  void _showOnlineBankingInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Online Banking'),
        content: const Text('This feature will be available soon. You will be able to connect your bank account for secure online payments.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCard(String cardId) async {
    try {
      await _firestore.collection('saved_cards').doc(cardId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Card deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting card: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class AddCardDialog extends StatefulWidget {
  final VoidCallback? onCardSaved;
  
  const AddCardDialog({super.key, this.onCardSaved});

  @override
  State<AddCardDialog> createState() => _AddCardDialogState();
}

class _AddCardDialogState extends State<AddCardDialog> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  final _formKey = GlobalKey<FormState>();
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Card'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _cardNumberController,
                decoration: const InputDecoration(
                  labelText: 'Card Number',
                  hintText: '1234 5678 9012 3456',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter card number';
                  }
                  if (value.length != 19) {
                    return 'Card number must be 16 digits';
                  }
                  return null;
                },
                onChanged: (value) {
                  // Auto-format card number
                  if (value.length == 16 && !value.contains(' ')) {
                    final formatted = value.replaceAllMapped(
                      RegExp(r'.{4}'),
                      (match) => '${match.group(0)} ',
                    ).trim();
                    _cardNumberController.value = _cardNumberController.value.copyWith(
                      text: formatted,
                      selection: TextSelection.collapsed(offset: formatted.length),
                    );
                  }
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _expiryController,
                      decoration: const InputDecoration(
                        labelText: 'MM/YY',
                        hintText: '12/25',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Enter expiry date';
                        }
                        if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(value)) {
                          return 'Format: MM/YY';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        // Auto-format expiry date
                        if (value.length == 2 && !value.contains('/')) {
                          _expiryController.value = _expiryController.value.copyWith(
                            text: '$value/',
                            selection: TextSelection.collapsed(offset: 3),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _cvvController,
                      decoration: const InputDecoration(
                        labelText: 'CVV',
                        hintText: '123',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Enter CVV';
                        }
                        if (value.length != 3) {
                          return 'CVV must be 3 digits';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Cardholder Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter cardholder name';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        _isLoading
            ? const CircularProgressIndicator()
            : ElevatedButton(
                onPressed: _saveCard,
                child: const Text('Save Card'),
              ),
      ],
    );
  }

  Future<void> _saveCard() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      try {
        final user = _auth.currentUser;
        if (user == null) throw Exception('User not logged in');

        final cardNumber = _cardNumberController.text.replaceAll(' ', '');
        final last4 = cardNumber.substring(cardNumber.length - 4);
        
        // Determine card type based on first digit
        final cardType = _getCardType(cardNumber);

        // Save card to Firestore
        await _firestore.collection('saved_cards').add({
          'userId': user.uid,
          'cardNumber': cardNumber, // In real app, this should be encrypted
          'last4': last4,
          'cardType': cardType,
          'expiry': _expiryController.text,
          'cardholderName': _nameController.text,
          'isDefault': false,
          'createdAt': FieldValue.serverTimestamp(),
        });

        setState(() => _isLoading = false);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Card added successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          widget.onCardSaved?.call();
          Navigator.pop(context);
        }
      } catch (e) {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error saving card: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  String _getCardType(String cardNumber) {
    if (cardNumber.startsWith('4')) return 'Visa';
    if (cardNumber.startsWith('5')) return 'MasterCard';
    if (cardNumber.startsWith('6')) return 'Discover';
    if (cardNumber.startsWith('3')) return 'American Express';
    return 'Credit Card';
  }
}