import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';
import 'package:get/get.dart';

import '../../../../../services/auth_service.dart';
// import '../../../../../services/user_service.dart';
// import '../../../routes/app_pages.dart';
// import '../../dashboard/controllers/dashboard_controller.dart';
// import '../../login/controllers/authentication_controller.dart';
import '../../login/controllers/login_controller.dart';

class AuthSocialMediaButtons extends GetWidget<AuthService> {
  final ValueChanged<bool> isProcessing;
  final LoginController authController = Get.put(LoginController());

  AuthSocialMediaButtons({
    Key? key,
    required this.isProcessing,
  }) : super(key: key);

  void _navigateScreen() {
    String? afterLoginRoute;
    if (Get.rootDelegate.parameters.containsKey('then')) {
      afterLoginRoute = Get.rootDelegate.parameters['then']!;
    }
    if (afterLoginRoute != null) {
      Get.rootDelegate.toNamed(afterLoginRoute);
    } else {
      Get.rootDelegate.toNamed(DashboardRoutes.DASHBOARD);
    }
  }

  Future<void> _signIn(String loginby) async {
    isProcessing(true);
    await controller.globalLogin(loginby: loginby).then((_response) {
      isProcessing(_response);
      if (_response) {
        _navigateScreen();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildButton(
            context,
            onPressed: () => _signIn("google"),
            icon: 'assets/icons/google.png',
            label: 'Continue with Google',
          ),
          // Sign in with Apple (App Store Review Guideline 4.8), iOS only.
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) ...[
            const SizedBox(height: 12),
            _buildButton(
              context,
              onPressed: () => _signIn("apple"),
              icon: 'assets/icons/apple.png',
              label: 'Sign in with Apple',
              apple: true,
            ),
          ],
        ],
      ),
    );
  }
}

Widget _buildButton(
  BuildContext context, {
  required VoidCallback onPressed,
  required String icon,
  required String label,
  bool apple = false,
}) {
  return SizedBox(
    width: double.infinity,
    height: 48,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      // Apple's white button style: black text on white, black outline.
      style: OutlinedButton.styleFrom(
        backgroundColor: apple ? Colors.white : null,
        foregroundColor: apple ? Colors.black : null,
        side: apple ? const BorderSide(color: Colors.black) : null,
        shape: const StadiumBorder(),
      ),
      icon: Image.asset(icon, width: 20, height: 20),
      label: Text(label),
    ),
  );
}
