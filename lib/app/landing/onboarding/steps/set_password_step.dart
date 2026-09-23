import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../views/widgets/landing_ui_kit.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_kit.dart';

/// Replaces the temp password (emailed at sign-up) with one the owner
/// actually chose - satisfies "ask them to reset password with a new
/// password once set."
class SetPasswordStep extends StatefulWidget {
  final OnboardingController controller;
  final VoidCallback onNext;

  const SetPasswordStep({Key? key, required this.controller, required this.onNext}) : super(key: key);

  @override
  State<SetPasswordStep> createState() => _SetPasswordStepState();
}

class _SetPasswordStepState extends State<SetPasswordStep> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final bool ok = await widget.controller.setNewPassword(_passwordController.text);
    if (!mounted) return;
    if (ok) {
      widget.onNext();
    } else {
      setState(() => _error = widget.controller.errorMessage.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String name = widget.controller.ownerFirstName;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OnboardingHeading(
            title: name.isEmpty ? 'First, pick a password' : 'Welcome, $name. Pick a password',
            subtitle: 'You signed up with a temporary one we emailed you. Choose your own to keep the account yours.',
          ),
          const SizedBox(height: 28),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OnboardingField(
                  controller: _passwordController,
                  label: 'New password',
                  helper: 'At least 8 characters',
                  obscureText: true,
                  validator: (v) => (v == null || v.length < 8) ? 'At least 8 characters' : null,
                ),
                const SizedBox(height: 18),
                OnboardingField(
                  controller: _confirmController,
                  label: 'Confirm password',
                  obscureText: true,
                  validator: (v) => (v != _passwordController.text) ? "Passwords don't match" : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: landingBodyFont(size: 13, color: const Color(0xFFD14343))),
                ],
              ],
            ),
          ),
          const SizedBox(height: 28),
          Obx(
            () => widget.controller.isBusy.value
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(strokeWidth: 2, color: LandingPalette.ink),
                    ),
                  )
                : PrimaryPillButton(label: 'Continue', onPressed: _submit),
          ),
        ],
      ),
    );
  }
}
