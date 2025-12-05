// screens/wallet_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/wallet_service.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final List<Map<String, dynamic>> _topUpOptions = [
    {'amount': 500, 'label': 'LKR 500'},
    {'amount': 1000, 'label': 'LKR 1,000'},
    {'amount': 2000, 'label': 'LKR 2,000'},
    {'amount': 5000, 'label': 'LKR 5,000'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeWallet();
    });
  }

  Future<void> _initializeWallet() async {
    try {
      final walletService = context.read<WalletService>();
      await walletService.initializeWallet();
      await walletService.getWalletBalance();
    } catch (e) {
      print('Error initializing wallet: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletService = context.watch<WalletService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Wallet'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Wallet Balance Card
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      'Current Balance',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      // FIXED: Null safety check for balance
                      'LKR ${(walletService.balance ?? 0.0).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildActionButton(
                          Icons.add,
                          'Add Money',
                          Colors.green,
                          _showAddMoneyDialog,
                        ),
                        _buildActionButton(
                          Icons.history,
                          'History',
                          Colors.blue,
                          _showTransactionHistory,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Quick Top-up Section
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quick Top-up',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Select amount to add to your wallet',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _topUpOptions.map((option) {
                        return ActionChip(
                          label: Text(option['label']),
                          onPressed: () => _processTopUp(option['amount'].toDouble()),
                          backgroundColor: Colors.green.shade50,
                          labelStyle: const TextStyle(
                            fontWeight: FontWeight.w500,
                            color: Colors.green,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Transaction History Preview
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Transactions',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: _showTransactionHistory,
                          child: const Text('View All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildTransactionHistoryPreview(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: IconButton(
            icon: Icon(icon, color: color),
            onPressed: onTap,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionHistoryPreview() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: context.read<WalletService>().getTransactionHistory(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'No transactions yet',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          );
        }

        final transactions = snapshot.data!.take(3).toList();

        return Column(
          children: transactions.map((transaction) {
            final isDeposit = transaction['type'] == 'deposit';
            
            // FIXED: Null safety for transaction amounts
            final amount = transaction['amount']?.toDouble() ?? 0.0;
            final description = transaction['description'] ?? 'Transaction';
            final createdAt = transaction['createdAt']?.toDate();
            
            return ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDeposit ? Colors.green.shade50 : Colors.blue.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isDeposit ? Icons.add : Icons.remove,
                  color: isDeposit ? Colors.green : Colors.blue,
                  size: 20,
                ),
              ),
              title: Text(description),
              subtitle: Text(
                _formatDate(createdAt),
                style: TextStyle(color: Colors.grey.shade600),
              ),
              trailing: Text(
                '${isDeposit ? '+' : '-'} LKR ${amount.toStringAsFixed(2)}',
                style: TextStyle(
                  color: isDeposit ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown date';
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showAddMoneyDialog() {
    showDialog(
      context: context,
      builder: (context) => AddMoneyDialog(),
    );
  }

  void _showTransactionHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TransactionHistoryScreen()),
    );
  }

  void _processTopUp(double amount) {
    _showPaymentMethodDialog(amount);
  }

  void _showPaymentMethodDialog(double amount) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add LKR ${amount.toStringAsFixed(2)}'),
        content: const Text('Select payment method:'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => _processWalletTopUp(amount, 'card'),
            child: const Text('Credit/Debit Card'),
          ),
          ElevatedButton(
            onPressed: () => _processWalletTopUp(amount, 'online'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Online Banking'),
          ),
        ],
      ),
    );
  }

  void _processWalletTopUp(double amount, String paymentMethod) {
    Navigator.pop(context); // Close payment method dialog
    
    final walletService = context.read<WalletService>();
    
    walletService.addMoneyToWallet(amount, paymentMethod).then((success) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully added LKR ${amount.toStringAsFixed(2)} to wallet'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to add money to wallet'),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  }
}

class AddMoneyDialog extends StatefulWidget {
  const AddMoneyDialog({super.key});

  @override
  State<AddMoneyDialog> createState() => _AddMoneyDialogState();
}

class _AddMoneyDialogState extends State<AddMoneyDialog> {
  final _amountController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Money to Wallet'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _amountController,
            decoration: const InputDecoration(
              labelText: 'Amount (LKR)',
              prefixText: 'LKR ',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),
          const Text('Or select quick amount:'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [500, 1000, 2000, 5000].map((amount) {
              return ActionChip(
                label: Text('LKR $amount'),
                onPressed: () {
                  _amountController.text = amount.toString();
                },
              );
            }).toList(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final amount = double.tryParse(_amountController.text) ?? 0.0;
            if (amount > 0) {
              Navigator.pop(context);
              _showPaymentMethodDialog(amount);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please enter a valid amount'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          child: const Text('Continue'),
        ),
      ],
    );
  }

  void _showPaymentMethodDialog(double amount) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add LKR ${amount.toStringAsFixed(2)}'),
        content: const Text('Select payment method:'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => _processTopUp(amount, 'card'),
            child: const Text('Credit/Debit Card'),
          ),
          ElevatedButton(
            onPressed: () => _processTopUp(amount, 'online'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Online Banking'),
          ),
        ],
      ),
    );
  }

  void _processTopUp(double amount, String paymentMethod) {
    Navigator.pop(context); // Close dialog
    
    final walletService = context.read<WalletService>();
    
    walletService.addMoneyToWallet(amount, paymentMethod).then((success) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully added LKR ${amount.toStringAsFixed(2)} to wallet'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to add money to wallet'),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  }
}

class TransactionHistoryScreen extends StatelessWidget {
  const TransactionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: context.read<WalletService>().getTransactionHistory(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'No transactions found',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          final transactions = snapshot.data!;

          return ListView.builder(
            itemCount: transactions.length,
            itemBuilder: (context, index) {
              final transaction = transactions[index];
              final isDeposit = transaction['type'] == 'deposit';
              
              // FIXED: Null safety for all transaction fields
              final amount = transaction['amount']?.toDouble() ?? 0.0;
              final description = transaction['description'] ?? 'Transaction';
              final createdAt = transaction['createdAt']?.toDate();
              final newBalance = transaction['newBalance']?.toDouble() ?? 0.0;
              
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isDeposit ? Colors.green.shade50 : Colors.blue.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isDeposit ? Icons.add : Icons.remove,
                      color: isDeposit ? Colors.green : Colors.blue,
                      size: 20,
                    ),
                  ),
                  title: Text(description),
                  subtitle: Text(
                    _formatDate(createdAt),
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${isDeposit ? '+' : '-'} LKR ${amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: isDeposit ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Balance: LKR ${newBalance.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown date';
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}