import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../onboarding/widgets/onboarding_kit.dart';
import '../sign_up_controller.dart';
import 'widgets/landing_ui_kit.dart';

/// Collects the essentials for a new shop owner (no password field — a
/// temporary password is generated and emailed, per the "instant
/// self-service sign-up with a temp password" design). On success, hands
/// off to [onSignedUp], which moves into the onboarding wizard.
///
/// Laid out as a split: the form on one side, and on the other a short,
/// concrete promise of what happens next. A new merchant handing over
/// their details deserves to see where this is going before they type.
class SignUpView extends StatefulWidget {
  final VoidCallback onBackToLanding;
  final void Function() onSignedUp;

  const SignUpView({Key? key, required this.onBackToLanding, required this.onSignedUp})
      : super(key: key);

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final SignUpController _controller = Get.put(SignUpController());

  @override
  void dispose() {
    _businessNameController.dispose();
    _ownerNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final String? error = await _controller.signUp(
      businessName: _businessNameController.text.trim(),
      ownerName: _ownerNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
    );
    if (error != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    widget.onSignedUp();
  }

  @override
  Widget build(BuildContext context) {
    final bool wide = MediaQuery.of(context).size.width >= 980;
    return Scaffold(
      backgroundColor: LandingPalette.canvas,
      body: Stack(
        children: [
          const Positioned(top: -160, right: -140, child: AmbientGlow(size: 420, color: LandingPalette.aloe)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 1000 : 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextButton.icon(
                        onPressed: widget.onBackToLanding,
                        icon: const Icon(Icons.arrow_back_rounded, size: 16, color: LandingPalette.shade60),
                        label: Text('Back', style: landingBodyFont(size: 13.5)),
                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                      ),
                      const SizedBox(height: 16),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _formPanel(context)),
                            const SizedBox(width: 64),
                            const Expanded(child: _WhatHappensNext()),
                          ],
                        )
                      else
                        _formPanel(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formPanel(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const OnboardingHeading(
            title: 'Set Up Your Store',
            subtitle: "Four details and you're in. We'll email a temporary password — "
                "you'll pick your own on the next screen.",
          ),
          const SizedBox(height: 28),
          OnboardingField(
            controller: _businessNameController,
            label: 'Business / shop name',
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: 18),
          OnboardingField(
            controller: _ownerNameController,
            label: 'Your name',
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: 18),
          OnboardingField(
            controller: _emailController,
            label: 'Email',
            keyboardType: TextInputType.emailAddress,
            helper: "Where we'll send your temporary password",
            validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 18),
          OnboardingField(
            controller: _phoneController,
            label: 'Phone number',
            keyboardType: TextInputType.phone,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: 28),
          Obx(
            () => _controller.isSubmitting.value
                ? Row(
                    children: [
                      const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2, color: LandingPalette.ink),
                      ),
                      const SizedBox(width: 14),
                      Text('Creating your account…', style: landingBodyFont(size: 14)),
                    ],
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: PrimaryPillButton(label: 'Create My Account', onPressed: _submit),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Sets expectations before the form is filled in, so "what am I signing
/// up for" is answered on the same screen as the question.
class _WhatHappensNext extends StatelessWidget {
  const _WhatHappensNext();

  static const List<List<String>> _steps = [
    ['Pick a password', 'Takes a few seconds — the emailed one is temporary.'],
    ['Tell us what you sell', 'One tap. It shapes how your storefront is set up.'],
    ['Add your shop details', 'Name, address, phone. Everything else is optional.'],
    ['Put up your first product', 'And your storefront is live for customers.'],
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: LandingPalette.canvasElevated,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: LandingPalette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EyebrowPill(label: 'About 5 minutes'),
          const SizedBox(height: 20),
          Text('What happens next', style: landingDisplayFont(size: 22, weight: FontWeight.w600)),
          const SizedBox(height: 24),
          for (int i = 0; i < _steps.length; i++) ...[
            if (i > 0) const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: LandingPalette.aloe, shape: BoxShape.circle),
                  child: Text(
                    '${i + 1}',
                    style: landingBodyFont(size: 12, weight: FontWeight.w700, color: LandingPalette.ink),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _steps[i][0],
                        style: landingBodyFont(size: 14.5, weight: FontWeight.w600, color: LandingPalette.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(_steps[i][1], style: landingBodyFont(size: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
