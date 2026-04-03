import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/restaurant.dart';
import '../../services/firestore_service.dart';

class ManagePaymentsScreen extends StatefulWidget {
  const ManagePaymentsScreen({
    super.key,
    required this.firestoreService,
    required this.restaurantId,
  });

  final FirestoreService firestoreService;
  final String restaurantId;

  @override
  State<ManagePaymentsScreen> createState() => _ManagePaymentsScreenState();
}

class _ManagePaymentsScreenState extends State<ManagePaymentsScreen> {
  static const int _subscriptionPrice = 5000;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _holderNameController = TextEditingController();
  final TextEditingController _expiryController = TextEditingController();
  final TextEditingController _cvvController = TextEditingController();

  static const List<String> _banks = <String>[
    'Halyk Bank',
    'Kaspi Bank',
    'Eurasian Bank',
  ];

  String? _selectedBank;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _cardNumberController.dispose();
    _holderNameController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  Future<void> _activateSubscription(Restaurant restaurant) async {
    if (_selectedBank == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a bank')),
      );
      return;
    }

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter full card information')),
      );
      return;
    }
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      await widget.firestoreService.activateRestaurantSubscription(
        restaurantId: restaurant.id,
        bank: _selectedBank!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subscription activated')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save subscription status')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Restaurant?>(
      stream: widget.firestoreService.streamRestaurant(widget.restaurantId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Could not load payment details.'),
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final restaurant = snapshot.data;
        final restaurantName = restaurant?.name ?? 'Restaurant';
        final isSubscribed = restaurant?.subscriptionActive ?? false;
        if (_selectedBank == null && restaurant?.subscriptionBank != null) {
          _selectedBank = restaurant!.subscriptionBank;
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Payments')),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFF0E6DB)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: const Color(0xFFF6EBDD),
                          child: Icon(
                            isSubscribed
                                ? Icons.verified_outlined
                                : Icons.schedule_outlined,
                            color: const Color(0xFF7D5331),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                restaurantName,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isSubscribed
                                    ? 'Subscription: Active'
                                    : 'Subscription: Not Active',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'App Subscription',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Subscription gives your restaurant access to customer bookings in the app.',
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFF0E6DB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Booking Access Plan', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(
                          '$_subscriptionPrice KZT / month',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 12),
                        const Text('Includes:'),
                        const SizedBox(height: 6),
                        const Text('• Receive customer bookings'),
                        const Text('• Reservation management tools'),
                        const Text('• Admin analytics and updates'),
                        const SizedBox(height: 10),
                        const Text('Billing cycle: Monthly'),
                        const Text('Next renewal: 30 days after activation'),
                        const SizedBox(height: 14),
                        Text('Choose payment bank', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _banks.map((bank) {
                            final selected = _selectedBank == bank;
                            return ChoiceChip(
                              label: Text(bank),
                              selected: selected,
                              onSelected: isSubscribed
                                  ? null
                                  : (_) {
                                      setState(() => _selectedBank = bank);
                                    },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _cardNumberController,
                                keyboardType: TextInputType.number,
                                enabled: !isSubscribed,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(16),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Card Number',
                                  hintText: '16 digits',
                                ),
                                validator: (value) {
                                  final digits =
                                      (value ?? '').replaceAll(RegExp(r'\s+'), '');
                                  if (digits.length != 16 || int.tryParse(digits) == null) {
                                    return 'Enter a valid 16-digit card number';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _holderNameController,
                                enabled: !isSubscribed,
                                decoration: const InputDecoration(
                                  labelText: 'Card Holder Name',
                                  hintText: 'Name Surname',
                                ),
                                validator: (value) {
                                  if ((value ?? '')
                                          .trim()
                                          .split(' ')
                                          .where((e) => e.isNotEmpty)
                                          .length <
                                      2) {
                                    return 'Enter full name';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _expiryController,
                                      keyboardType: TextInputType.number,
                                      enabled: !isSubscribed,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(4),
                                        _ExpiryDateTextFormatter(),
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'Expiry',
                                        hintText: 'MM/YY',
                                      ),
                                      validator: (value) {
                                        final text = (value ?? '').trim();
                                        final regex = RegExp(r'^(0[1-9]|1[0-2])\/\d{2}$');
                                        if (!regex.hasMatch(text)) {
                                          return 'MM/YY';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _cvvController,
                                      keyboardType: TextInputType.number,
                                      enabled: !isSubscribed,
                                      obscureText: true,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(3),
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'CVV',
                                        hintText: '3 digits',
                                      ),
                                      validator: (value) {
                                        final digits = (value ?? '').trim();
                                        if (digits.length != 3 || int.tryParse(digits) == null) {
                                          return 'CVV';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              if (restaurant?.subscriptionBank != null) ...[
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Saved bank: ${restaurant!.subscriptionBank}',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              ElevatedButton(
                                onPressed: isSubscribed || restaurant == null || _isSubmitting
                                    ? null
                                    : () => _activateSubscription(restaurant),
                                child: Text(
                                  isSubscribed
                                      ? 'Subscription Active'
                                      : _isSubmitting
                                          ? 'Saving...'
                                          : 'Activate Subscription',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
}

class _ExpiryDateTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll('/', '');
    if (digits.length > 4) {
      digits = digits.substring(0, 4);
    }
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 2) {
        buffer.write('/');
      }
      buffer.write(digits[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
