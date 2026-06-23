import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:monnify_payment_sdk/monnify_payment_sdk.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monnify Test',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0066CC)),
        useMaterial3: true,
      ),
      home: const PaymentScreen(),
    );
  }
}

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final TextEditingController _amountController = TextEditingController(
    text: '100',
  );
  final TextEditingController _nameController = TextEditingController(
    text: 'Test Customer',
  );
  final TextEditingController _emailController = TextEditingController(
    text: 'test@example.com',
  );

  // Replace with your Monnify test API key and contract code from
  // https://app.monnify.com/developer -> API Keys & Webhooks
  static const String _apiKey = 'MK_TEST_MRP986PBE2';
  static const String _contractCode = '7059707855';

  Monnify? _monnify;
  String _status = 'Not initialized';
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _initializeMonnify();
  }

  Future<void> _initializeMonnify() async {
    try {
      _monnify = await Monnify.initialize(
        applicationMode: ApplicationMode.TEST,
        apiKey: _apiKey,
        contractCode: _contractCode,
      );
      setState(() {
        if (_monnify != null) {
          _status = 'SDK initialized (TEST mode)';
        } else {
          _status =
              'Initialization failed: SDK returned null.\n'
              'Check that your API key matches TEST mode (should start with MK_TEST_).';
        }
        _isInitializing = false;
      });
    } catch (e) {
      log('Monnify init error: $e');
      setState(() {
        _status = 'Initialization failed: $e';
        _isInitializing = false;
      });
    }
  }

  Future<void> _pay() async {
    if (_monnify == null) {
      _showSnackBar('SDK not initialized');
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      _showSnackBar('Enter a valid amount');
      return;
    }

    final paymentReference = DateTime.now().millisecondsSinceEpoch.toString();

    final transaction = TransactionDetails().copyWith(
      amount: amount,
      currencyCode: 'NGN',
      customerName: _nameController.text.trim(),
      customerEmail: _emailController.text.trim(),
      paymentReference: paymentReference,
      paymentMethods: [
        PaymentMethod.CARD,
        PaymentMethod.ACCOUNT_TRANSFER,
        PaymentMethod.USSD,
      ],
    );

    try {
      final response = await _monnify!.initializePayment(
        transaction: transaction,
      );
      log('Payment response: $response');
      setState(
        () => _status =
            'Status: ${response?.transactionStatus ?? "unknown"}\n'
            'Ref: ${response?.transactionReference ?? "-"}',
      );
      _showSnackBar('Payment result: ${response?.transactionStatus}');
    } on MonnifyException catch (e) {
      log('MonnifyException: $e');
      setState(() => _status = 'Error: ${e.toString()}');
      _showSnackBar(e.toString());
    } catch (e) {
      log('Unexpected error: $e');
      setState(() => _status = 'Error: ${e.toString()}');
      _showSnackBar(e.toString());
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monnify Payment Test'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SDK Status',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    _isInitializing
                        ? const Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text('Initializing...'),
                            ],
                          )
                        : Text(_status),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              decoration: const InputDecoration(
                labelText: 'Amount (NGN)',
                border: OutlineInputBorder(),
                prefixText: '₦ ',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Customer Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Customer Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _isInitializing ? null : _pay,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text(
                'Pay with Monnify',
                style: TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Using TEST mode — no real charges apply.\nReplace API key & contract code before going live.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }
}
