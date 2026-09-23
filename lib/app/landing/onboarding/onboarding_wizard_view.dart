import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../services/auth_service.dart';
import '../navigate_full_page.dart';
import 'onboarding_controller.dart';
import 'steps/add_products_step.dart';
import 'steps/pick_region_step.dart';
import 'steps/set_password_step.dart';
import 'steps/shop_details_step.dart';

/// Reached either straight after sign-up (see SignUpController) or by a
/// fresh page load of `/onboarding` for an already-authenticated user.
/// Either way this is a brand-new app instance (see LandingFlowApp), so
/// AuthService.to.user starts out null even though the underlying Firebase
/// Auth session already persisted through the reload — [_restoreSession]
/// waits for that session to reappear before showing any step, and calls
/// AuthService.checkUser to repopulate it the same way an ordinary login
/// would.
class OnboardingWizardView extends StatefulWidget {
  final VoidCallback onFinished;

  const OnboardingWizardView({Key? key, required this.onFinished}) : super(key: key);

  @override
  State<OnboardingWizardView> createState() => _OnboardingWizardViewState();
}

class _OnboardingWizardViewState extends State<OnboardingWizardView> {
  final OnboardingController controller = Get.put(OnboardingController());
  bool _ready = false;
  bool _sessionMissing = false;

  static const List<String> _stepTitles = [
    'Set your password',
    'Pick your nearest market',
    'Shop details',
    'Add products',
  ];

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      try {
        user = await FirebaseAuth.instance
            .authStateChanges()
            .firstWhere((u) => u != null)
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        user = null;
      }
    }
    if (user == null) {
      setState(() => _sessionMissing = true);
      return;
    }
    await AuthService.to.checkUser(email: user.email, userData: user.obs);
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_sessionMissing) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("We couldn't find your sign-up session."),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => navigateFullPage('/'),
                child: const Text('Back to Sign Up'),
              ),
            ],
          ),
        ),
      );
    }
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Obx(() {
      final int step = controller.currentStep.value;
      return Scaffold(
        appBar: AppBar(
          title: Text('Set Up Your Store — ${_stepTitles[step]}'),
          automaticallyImplyLeading: false,
        ),
        body: Column(
          children: [
            LinearProgressIndicator(value: (step + 1) / _stepTitles.length),
            // Deliberately not an IndexedStack: that builds every child
            // immediately regardless of which index is shown, which meant
            // AddProductsStep's initState() (Get.put(ProductManagementController)
            // -> fetchShopId()) ran at step 0, before the shop existed -
            // caching an empty shopId that never got a chance to refresh
            // once the shop was actually created in step 3 (confirmed live
            // via the Playwright E2E suite: product creation always failed
            // with "Couldn't determine which shop this product belongs
            // to."). Only building the active step's widget means each
            // step's initState() runs exactly when it becomes current.
            Expanded(
              child: switch (step) {
                0 => SetPasswordStep(controller: controller, onNext: () => controller.currentStep.value = 1),
                1 => PickRegionStep(controller: controller, onNext: () => controller.currentStep.value = 2),
                2 => ShopDetailsStep(controller: controller, onNext: () => controller.currentStep.value = 3),
                _ => AddProductsStep(controller: controller, onFinish: widget.onFinished),
              },
            ),
          ],
        ),
      );
    });
  }
}
