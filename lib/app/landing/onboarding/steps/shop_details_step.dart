import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../services/data_service.dart';
import '../../views/widgets/landing_ui_kit.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_kit.dart';

/// Creates the actual `Shops` doc (see OnboardingController.createShop) —
/// the first shop-creation code path in this app; shops were previously
/// always seeded by hand.
///
/// Only three fields are required here now. The category moved to its own
/// visual step (shop_type_step.dart), the shop name and phone are
/// pre-filled from what the owner already typed at sign-up, and the
/// look-and-feel fields (logo, hours, currency, brand color) are folded
/// behind an optional section - they all have sensible defaults and
/// asking for them up front was the single biggest reason this screen
/// felt like a tax form.
class ShopDetailsStep extends StatefulWidget {
  final OnboardingController controller;
  final VoidCallback onNext;

  const ShopDetailsStep({Key? key, required this.controller, required this.onNext}) : super(key: key);

  @override
  State<ShopDetailsStep> createState() => _ShopDetailsStepState();
}

class _ShopDetailsStepState extends State<ShopDetailsStep> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _addressController = TextEditingController();
  late final TextEditingController _phoneController;

  static const List<String> _currencies = ['INR', 'USD', 'GBP', 'EUR'];
  static const List<String> _colorHexOptions = [
    '#48BF91', '#DF0019', '#2C71FF', '#B4790C', '#7367F0', '#1FAE5E',
  ];

  String _currency = _currencies.first;
  String _colorHex = _colorHexOptions.first;
  TimeOfDay _openingTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _closingTime = const TimeOfDay(hour: 21, minute: 0);
  String _logoUrl = '';
  bool _uploadingLogo = false;
  bool _showCustomization = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.controller.shopName.value);
    _phoneController = TextEditingController(text: widget.controller.ownerPhone.value);
  }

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
      category: widget.controller.shopCategory.value.isEmpty
          ? 'General Store'
          : widget.controller.shopCategory.value,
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
    final String category = widget.controller.shopCategory.value;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OnboardingHeading(
            title: 'Tell us about your shop',
            subtitle: category.isEmpty
                ? 'Just the basics — everything else can wait.'
                : 'Just the basics for your $category shop — everything else can wait.',
          ),
          const SizedBox(height: 28),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OnboardingField(
                  controller: _nameController,
                  label: 'Shop name',
                  helper: 'This is what customers will see',
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 18),
                OnboardingField(
                  controller: _addressController,
                  label: 'Address',
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 18),
                OnboardingField(
                  controller: _phoneController,
                  label: 'Phone number',
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _CustomizationSection(
            expanded: _showCustomization,
            onToggle: () => setState(() => _showCustomization = !_showCustomization),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: LandingPalette.aloe,
                      backgroundImage: _logoUrl.isNotEmpty ? NetworkImage(_logoUrl) : null,
                      child: _logoUrl.isEmpty
                          ? const Icon(Icons.storefront_rounded, color: LandingPalette.ink)
                          : null,
                    ),
                    const SizedBox(width: 16),
                    TextButton(
                      onPressed: _uploadingLogo ? null : _pickLogo,
                      style: TextButton.styleFrom(foregroundColor: LandingPalette.ink),
                      child: Text(
                        _uploadingLogo ? 'Uploading…' : 'Upload logo',
                        style: landingBodyFont(size: 14, weight: FontWeight.w600, color: LandingPalette.ink),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _QuietPicker(
                        label: 'Opens ${_formatTime(_openingTime)}',
                        onTap: () async {
                          final TimeOfDay? picked =
                              await showTimePicker(context: context, initialTime: _openingTime);
                          if (picked != null) setState(() => _openingTime = picked);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuietPicker(
                        label: 'Closes ${_formatTime(_closingTime)}',
                        onTap: () async {
                          final TimeOfDay? picked =
                              await showTimePicker(context: context, initialTime: _closingTime);
                          if (picked != null) setState(() => _closingTime = picked);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Currency', style: landingBodyFont(size: 13, weight: FontWeight.w600, color: LandingPalette.ink)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final String c in _currencies)
                      _MiniChip(
                        label: c,
                        selected: _currency == c,
                        onTap: () => setState(() => _currency = c),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Brand color', style: landingBodyFont(size: 13, weight: FontWeight.w600, color: LandingPalette.ink)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  children: _colorHexOptions.map((hex) {
                    final Color color = Color(int.parse('FF${hex.substring(1)}', radix: 16));
                    final bool selected = hex == _colorHex;
                    return GestureDetector(
                      onTap: () => setState(() => _colorHex = hex),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? LandingPalette.ink : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: selected
                            ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Obx(
            () => widget.controller.isBusy.value
                ? Row(
                    children: [
                      const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2, color: LandingPalette.ink),
                      ),
                      const SizedBox(width: 14),
                      Text('Building your storefront…', style: landingBodyFont(size: 14)),
                    ],
                  )
                : PrimaryPillButton(label: 'Continue', onPressed: _submit),
          ),
        ],
      ),
    );
  }
}

/// Progressive disclosure: everything in here has a working default, so
/// it stays closed unless the owner wants to touch it.
class _CustomizationSection extends StatelessWidget {
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;
  const _CustomizationSection({required this.expanded, required this.onToggle, required this.child});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Container(
        decoration: BoxDecoration(
          color: LandingPalette.canvasElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: LandingPalette.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: Row(
                  children: [
                    const Icon(Icons.palette_outlined, size: 18, color: LandingPalette.shade60),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Customize the look',
                            style: landingBodyFont(size: 14, weight: FontWeight.w600, color: LandingPalette.ink),
                          ),
                          Text('Logo, hours, currency, colour — optional', style: landingBodyFont(size: 12)),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(Icons.keyboard_arrow_down_rounded, color: LandingPalette.shade60),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: expanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                      child: child,
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuietPicker extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _QuietPicker({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: LandingPalette.ink,
        side: const BorderSide(color: LandingPalette.hairline),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(label, style: landingBodyFont(size: 13, color: LandingPalette.ink)),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _MiniChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? LandingPalette.ink : LandingPalette.canvas,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? LandingPalette.ink : LandingPalette.hairline),
        ),
        child: Text(
          label,
          style: landingBodyFont(
            size: 13,
            weight: FontWeight.w600,
            color: selected ? Colors.white : LandingPalette.ink,
          ),
        ),
      ),
    );
  }
}
