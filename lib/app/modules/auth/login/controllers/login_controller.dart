import 'package:bot_toast/bot_toast.dart';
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

  void _checkUserAndNavigate() {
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

  Future<void> handleLogin() async {
    if (emailLoginForm.valid) {
      await _authService
          .login(emailLoginForm.value)
          .then((bool? _isLoginSuccess) {
        if (_isLoginSuccess != null) {
          print("Was Login Success");
          print(_isLoginSuccess);
          if (_isLoginSuccess) {
            if (_authService.user.value != null) {
              print(_authService.user.value);
              // _checkUserTypeAndNavigate(_authService.user.value!);
              // _authService.getLogedInUserDetails();
              // _authService.enableOrDisableRoutes(_authService.user.value!);
              _checkUserAndNavigate();
            } else {
              BotToast.showText(text: 'Error login');
            }
          }
        }
      });
    } else {
      emailLoginForm.markAllAsTouched();
    }
  }
}
