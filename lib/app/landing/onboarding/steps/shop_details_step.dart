import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../services/data_service.dart';
import '../onboarding_controller.dart';

/// Creates the actual `Shops` doc (see OnboardingController.createShop) —
/// the first shop-creation code path in this app; shops were previously
/// always seeded by hand.
class ShopDetailsStep extends StatefulWidget {
  final OnboardingController controller;
  final VoidCallback onNext;

  const ShopDetailsStep({Key? key, required this.controller, required this.onNext}) : super(key: key);

  @override
  State<ShopDetailsStep> createState() => _ShopDetailsStepState();
}

class _ShopDetailsStepState extends State<ShopDetailsStep> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();

  static const List<String> _categories = [
    'Grocery', 'Fashion', 'Electronics', 'Pharmacy', 'Restaurant', 'General Store', 'Other',
  ];
  static const List<String> _currencies = ['INR', 'USD', 'GBP', 'EUR'];
  static const List<String> _colorHexOptions = [
    '#48BF91', '#DF0019', '#2C71FF', '#B4790C', '#7367F0', '#1FAE5E',
  ];

  String _category = _categories.first;
  String _currency = _currencies.first;
  String _colorHex = _colorHexOptions.first;
  TimeOfDay _openingTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _closingTime = const TimeOfDay(hour: 21, minute: 0);
  String _logoUrl = '';
  bool _uploadingLogo = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) {
    final int hour12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final String period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '${hour12.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} $period';
  }

  Future<void> _pickLogo() async {
    setState(() => _uploadingLogo = true);
    try {
      final String url = await DataService.to.uploadImage('shop-logo-${DateTime.now().millisecondsSinceEpoch}');
      if (url.isNotEmpty) setState(() => _logoUrl = url);
    } finally {
      if (mounted) setState(() => _uploadingLogo = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final bool ok = await widget.controller.createShop(
      name: _nameController.text.trim(),
      category: _category,
      address: _addressController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      openingTime: _formatTime(_openingTime),
      closingTime: _formatTime(_closingTime),
      currencyType: _currency,
      brandColorHex: _colorHex,
      logoUrl: _logoUrl,
    );
    if (!mounted) return;
    if (ok) {
      widget.onNext();
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(widget.controller.errorMessage.value)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundImage: _logoUrl.isNotEmpty ? NetworkImage(_logoUrl) : null,
                      child: _logoUrl.isEmpty ? const Icon(Icons.storefront_rounded) : null,
                    ),
                    const SizedBox(width: 16),
                    TextButton(
                      onPressed: _uploadingLogo ? null : _pickLogo,
                      child: Text(_uploadingLogo ? 'Uploading…' : 'Upload logo'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Shop name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Category'),
                  value: _category,
                  items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(labelText: 'Address'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final TimeOfDay? picked =
                              await showTimePicker(context: context, initialTime: _openingTime);
                          if (picked != null) setState(() => _openingTime = picked);
                        },
                        child: Text('Opens ${_formatTime(_openingTime)}'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final TimeOfDay? picked =
                              await showTimePicker(context: context, initialTime: _closingTime);
                          if (picked != null) setState(() => _closingTime = picked);
                        },
                        child: Text('Closes ${_formatTime(_closingTime)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Currency'),
                  value: _currency,
                  items: _currencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setState(() => _currency = v ?? _currency),
                ),
                const SizedBox(height: 16),
                const Text('Brand color'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  children: _colorHexOptions.map((hex) {
                    final Color color = Color(int.parse('FF${hex.substring(1)}', radix: 16));
                    final bool selected = hex == _colorHex;
                    return GestureDetector(
                      onTap: () => setState(() => _colorHex = hex),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: color,
                        child: selected ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                Obx(
                  () => ElevatedButton(
                    onPressed: widget.controller.isBusy.value ? null : _submit,
                    child: widget.controller.isBusy.value
                        ? const SizedBox(
                            height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Continue'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
