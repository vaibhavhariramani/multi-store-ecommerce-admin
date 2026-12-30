import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../services/auth_service.dart';
import '../../modules/products/product_management/controllers/product_management_controller.dart';
import '../navigate_full_page.dart';
import '../views/widgets/landing_ui_kit.dart';
import 'onboarding_controller.dart';
import 'steps/add_products_step.dart';
import 'steps/first_win_step.dart';
import 'steps/pick_region_step.dart';
import 'steps/set_password_step.dart';
import 'steps/shop_details_step.dart';
import 'steps/shop_type_step.dart';
import 'widgets/onboarding_kit.dart';

/// Reached either straight after sign-up (see SignUpController) or by a
/// fresh page load of `/onboarding` for an already-authenticated user.
/// Either way this is a brand-new app instance (see LandingFlowApp), so
/// AuthService.to.user starts out null even though the underlying Firebase
/// Auth session already persisted through the reload — [_restoreSession]
/// waits for that session to reappear before showing any step, and calls
/// AuthService.checkUser to repopulate it the same way an ordinary login
/// would.
///
/// The journey is: secure the account → what do you sell → where are you
/// → shop details → first product → the shop that now exists. Each step
/// asks one thing, and the answers feed the steps after it rather than
/// being collected for their own sake.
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

  static const List<String> _stepLabels = [
    'Secure',
    'Your shop',
    'Location',
    'Details',
    'Products',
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
    final bool opened =
        await AuthService.to.checkUser(email: user.email, userData: user.obs);
    if (!mounted) return;
    setState(() => opened ? _ready = true : _sessionMissing = true);
  }

  /// Both ways out of the product step land here - finishing with a
  /// product, or skipping it for later - so the welcome email is sent
  /// from one place rather than only on the happy path.
  Future<void> _finishOnboarding() async {
    controller.clearProgress();
    controller.goToStep(5);
    await controller.sendWelcomeEmail();
  }

  @override
  Widget build(BuildContext context) {
    if (_sessionMissing) {
      return Scaffold(
        backgroundColor: LandingPalette.canvas,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "We couldn't find your sign-up session",
                  style: landingDisplayFont(size: 26, weight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Text(
                  'Nothing is lost — signing in again picks up right where you left off.',
                  style: landingBodyFont(size: 15),
                ),
                const SizedBox(height: 24),
                PrimaryPillButton(label: 'Back to Sign Up', onPressed: () => navigateFullPage('/')),
              ],
            ),
          ),
        ),
      );
    }
    if (!_ready) {
      return const Scaffold(
        backgroundColor: LandingPalette.canvas,
        body: Center(child: CircularProgressIndicator(color: LandingPalette.ink)),
      );
    }

    return Obx(() {
      final int step = controller.currentStep.value;

      // The first-win screen sits outside the progress bar on purpose:
      // the journey is over by then, and showing "step 6 of 6" under a
      // celebration undercuts it.
      if (step >= 5) {
        return Scaffold(
          backgroundColor: LandingPalette.canvas,
          body: Stack(
            children: [
              const Positioned(top: -160, right: -140, child: AmbientGlow(size: 460, color: LandingPalette.aloe)),
              const Positioned(bottom: -180, left: -160, child: AmbientGlow(size: 420, color: LandingPalette.pistachio)),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: FirstWinStep(
                        controller: controller,
                        productCount: Get.isRegistered<ProductManagementController>()
                            ? Get.find<ProductManagementController>().allProducts.length
                            : 0,
                        onGoToDashboard: widget.onFinished,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }

      return OnboardingScaffold(
        stepLabels: _stepLabels,
        currentIndex: step,
        onBack: step == 0 ? null : () => controller.goToStep(step - 1),
        // Only offered where the answer genuinely isn't needed yet: the
        // password, region and shop details all feed the shop this flow
        // creates, so they can't be skipped - but the owner never has to
        // add a product tonight to keep their account.
        onSkip: step == 4 ? _finishOnboarding : null,
        skipLabel: "I'll do this later",
        child: switch (step) {
          0 => SetPasswordStep(controller: controller, onNext: () => controller.goToStep(1)),
          1 => ShopTypeStep(controller: controller, onNext: () => controller.goToStep(2)),
          2 => PickRegionStep(controller: controller, onNext: () => controller.goToStep(3)),
          3 => ShopDetailsStep(controller: controller, onNext: () => controller.goToStep(4)),
          _ => AddProductsStep(controller: controller, onFinish: _finishOnboarding),
        },
      );
    });
  }
}
