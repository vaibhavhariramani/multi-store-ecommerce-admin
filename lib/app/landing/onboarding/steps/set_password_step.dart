import 'package:flutter/material.dart';

import '../onboarding_controller.dart';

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
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "You signed up with a temporary password sent to your email. "
                  'Set a new one to continue.',
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                  validator: (v) =>
                      (v == null || v.length < 8) ? 'At least 8 characters' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Confirm password'),
                  validator: (v) => (v != _passwordController.text) ? "Passwords don't match" : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 24),
                ElevatedButton(onPressed: _submit, child: const Text('Continue')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
