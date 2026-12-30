import 'package:flutter_dashboard/flutter_dashboard.dart';

import '../../../../../services/auth_service.dart';
import '../admin_auth_forms.dart';

class LoginController extends GetxController {
  final AuthService _authService = AuthService.to;
  final RxBool isLoginPassVisible = true.obs,
      isRegisterPassVisible = false.obs,
      isRegisterConfirmPassVisible = false.obs,
      isAuthProcessing = false.obs;
  final FormGroup emailLoginForm = buildAdminLoginForm();
  final FormGroup newPasswordForm = buildNewPasswordForm();

  final RxBool isPasswordVisible = false.obs;

  final RxBool isLogingIn = true.obs;
  final RxBool isCreatingNewPassword = false.obs;

  /// The page asked for before sign-in, or the dashboard.
  void _openPanel() {
    final String? then = Get.rootDelegate.parameters['then'];
    final bool isPanelPage = then?.startsWith(DashboardRoutes.DASHBOARD) ?? false;
    Get.rootDelegate.toNamed(isPanelPage ? then! : DashboardRoutes.DASHBOARD);
  }

  Future<void> handleLogin() async {
    if (!emailLoginForm.valid) {
      emailLoginForm.markAllAsTouched();
      return;
    }
    await _signIn(() => _authService.login(emailLoginForm.value));
  }

  /// Google or Apple.
  Future<void> signInWith(String provider) =>
      _signIn(() => _authService.globalLogin(loginby: provider));

  /// Every sign-in method goes through here: the page shows a spinner until
  /// the account is accepted, then the panel opens. A refusal is
  /// explained by [AuthService.signInError].
  Future<void> _signIn(Future<bool> Function() attempt) async {
    if (isAuthProcessing.value) return;
    isAuthProcessing(true);
    _authService.signInError('');
    try {
      if (await attempt()) {
        _openPanel();
        // Keep the spinner up while the page changes, so the form doesn't
        // flash back.
        await Future.delayed(const Duration(milliseconds: 600));
      }
    } catch (e) {
      Get.log('Sign-in failed: $e');
      _authService.signInError('Sign-in failed. Please try again.'.tr);
    } finally {
      isAuthProcessing(false);
    }
  }
}
