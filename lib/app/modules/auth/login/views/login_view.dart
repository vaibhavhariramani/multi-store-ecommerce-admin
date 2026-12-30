import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';
import 'package:vdsadmin/app/modules/auth/widgets/components/social_media_auth_button.dart';
import '../../../../../services/auth_service.dart';
import '../../../../../themes/app_theme.dart';
import '../controllers/login_controller.dart';

class LoginView extends GetResponsiveView<LoginController> {
  LoginView({Key? key}) : super(key: key);

  FlutterDashboardMaterialApp get dashboard =>
      FlutterDashboardMaterialApp.of(screen.context);

  @override
  Widget build(BuildContext context) {
    screen.context = context;
    return Scaffold(
        body: _withProgress(ReactiveFormBuilder(
      form: () => controller.emailLoginForm,
      builder: (BuildContext context, FormGroup _form, Widget? child) {
        return screen.isDesktop
            ? buildDesktopView(
                form: controller.isLogingIn.isTrue
                    ? _form
                    : controller.newPasswordForm,
              )
            : buildDefaultView(
                context,
                form: _form,
              );
      },
    )));
  }

  /// Why the last attempt failed. Stays until the next one.
  Widget _signInError() {
    return Obx(() {
      final String message = AuthService.to.signInError.value;
      if (message.isEmpty) return const SizedBox.shrink();
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: AppSpacing.lg),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppSemanticColors.dangerBg,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: AppText.bodySmall.copyWith(color: AppSemanticColors.danger),
        ),
      );
    });
  }

  /// Covers the form with a spinner while a sign-in is being checked.
  Widget _withProgress(Widget form) {
    return Stack(
      fit: StackFit.expand,
      children: [
        form,
        Obx(() {
          if (!controller.isAuthProcessing.value) return const SizedBox.shrink();
          final ThemeData theme = Theme.of(screen.context);
          return AbsorbPointer(
            child: ColoredBox(
              color: theme.scaffoldBackgroundColor.withOpacity(0.92),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppColors.brand),
                    const SizedBox(height: 20),
                    Text('Signing you in…'.tr, style: theme.textTheme.titleMedium),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget buildDesktopView({required FormGroup form}) {
    return SizedBox(
      width: double.maxFinite,
      height: screen.height,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: screen.width * 0.02,
          vertical: screen.height * 0.05,
        ),
        child: Card(
          color: Theme.of(screen.context).scaffoldBackgroundColor,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
          ),
          clipBehavior: Clip.antiAliasWithSaveLayer,
          elevation: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: screen.width >= 1600
                        ? screen.width * 0.06
                        : screen.width * 0.02,
                    // vertical: Get.height * 0.05,
                    vertical: 10,
                  ),
                  child: Material(
                    elevation: 5,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Get.isDarkMode
                            ? Theme.of(screen.context).cardColor
                            : const Color(0xffffffff).withOpacity(0.26),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 60.0,
                        ),
                        child: SizedBox(
                          height: double.maxFinite,
                          child: Center(
                            child: SizedBox(
                              width: screen.isDesktop
                                  ? screen.width * 0.4
                                  : Get.width * 0.85,
                              child: Obx(
                                () => CustomScrollView(
                                  slivers: [
                                    SliverVisibility(
                                      visible: controller.isLogingIn.isTrue,
                                      sliver: SliverFillRemaining(
                                        hasScrollBody: false,
                                        child: Center(
                                          child: Column(
                                            crossAxisAlignment: screen.isDesktop
                                                ? CrossAxisAlignment.start
                                                : CrossAxisAlignment.center,
                                            mainAxisAlignment: screen.isDesktop
                                                ? MainAxisAlignment.start
                                                : MainAxisAlignment.center,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // if (screen.isDesktop) const Spacer(),
                                              ...buildSimpleContent(),
                                              Divider(
                                                color: Colors.transparent,
                                                height:
                                                    screen.isDesktop ? 100 : 50,
                                              ),
                                              loginFormView(
                                                screen.context,
                                                form: form,
                                                isDesktop: screen.isDesktop,
                                              ),
                                              // if (screen.isDesktop) const Spacer(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    SliverVisibility(
                                      visible: controller.isLogingIn.isFalse &&
                                          controller
                                              .isCreatingNewPassword.isFalse,
                                      sliver: SliverFillRemaining(
                                        hasScrollBody: false,
                                        child: Center(
                                          child: Column(
                                            crossAxisAlignment: screen.isDesktop
                                                ? CrossAxisAlignment.start
                                                : CrossAxisAlignment.center,
                                            mainAxisAlignment: screen.isDesktop
                                                ? MainAxisAlignment.start
                                                : MainAxisAlignment.center,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // if (screen.isDesktop) const Spacer(),
                                              ...buildForgetPContent(),
                                              Divider(
                                                color: Colors.transparent,
                                                height:
                                                    screen.isDesktop ? 100 : 50,
                                              ),
                                              forgotPasswordView(
                                                screen.context,
                                                form: form,
                                                isDesktop: screen.isDesktop,
                                              ),
                                              // if (screen.isDesktop) const Spacer(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    SliverVisibility(
                                      visible: controller.isLogingIn.isFalse &&
                                          controller
                                              .isCreatingNewPassword.isTrue,
                                      sliver: SliverFillRemaining(
                                        hasScrollBody: false,
                                        child: Center(
                                          child: Column(
                                            crossAxisAlignment: screen.isDesktop
                                                ? CrossAxisAlignment.start
                                                : CrossAxisAlignment.center,
                                            mainAxisAlignment: screen.isDesktop
                                                ? MainAxisAlignment.start
                                                : MainAxisAlignment.center,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // if (screen.isDesktop) const Spacer(),
                                              ...buildCreateNewPContent(),
                                              Divider(
                                                color: Colors.transparent,
                                                height:
                                                    screen.isDesktop ? 100 : 50,
                                              ),
                                              newPasswordView(
                                                screen.context,
                                                form: form,
                                                isDesktop: screen.isDesktop,
                                              ),
                                              // if (screen.isDesktop) const Spacer(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(
                width: 20,
              ),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Get.isDarkMode
                        ? Theme.of(screen.context).cardColor
                        : const Color(0xff28C76F).withOpacity(0.26),
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  child: SizedBox(
                    height: double.maxFinite,
                    child: buildBrandLogo(screen.isDesktop),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildDefaultView(BuildContext context, {required FormGroup form}) {
    return Obx(
      () => CustomScrollView(
        controller: ScrollController(),
        physics: const ClampingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: buildBrandLogo(screen.isDesktop),
          ),
          SliverVisibility(
            visible: controller.isLogingIn.isTrue,
            sliver: SliverToBoxAdapter(
              child: Center(
                child: loginFormView(
                  context,
                  form: form,
                  isDesktop: false,
                ),
              ),
            ),
          ),
          SliverVisibility(
            visible: controller.isLogingIn.isFalse &&
                controller.isCreatingNewPassword.isFalse,
            sliver: SliverToBoxAdapter(
              child: Center(
                child: forgotPasswordView(
                  context,
                  form: form,
                  isDesktop: false,
                ),
              ),
            ),
          ),
          SliverVisibility(
            visible: controller.isLogingIn.isFalse &&
                controller.isCreatingNewPassword.isTrue,
            sliver: SliverToBoxAdapter(
              child: Center(
                child: newPasswordView(
                  context,
                  form: form,
                  isDesktop: false,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBrandLogo(bool isDesktop) {
    return Center(
      child: SizedBox.square(
        dimension: screen.isDesktop
            ? screen.width <= 1920
                ? Get.width * 0.3
                : 580
            : 250,
        child: RotationTransition(
          turns: screen.isDesktop
              ? const AlwaysStoppedAnimation(0 / 360)
              : const AlwaysStoppedAnimation(0 / 360),
          child: dashboard.config.brandLogo,
        ),
      ),
    );
  }

  Widget loginFormView(BuildContext context,
      {required FormGroup form, required bool isDesktop}) {
    return SizedBox(
      width: isDesktop ? screen.width * 0.4 : Get.width * 0.85,
      child: Center(
        child: Column(
          crossAxisAlignment:
              isDesktop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          mainAxisAlignment:
              isDesktop ? MainAxisAlignment.start : MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'Email Address',
                textScaleFactor: Get.textScaleFactor,
                style: Theme.of(screen.context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(screen.context).disabledColor,
                    ),
              ),
            ),
            ReactiveTextField(
              formControlName: 'email',
              validationMessages: {
                ValidationMessage.required: (_) => 'Email can not be empty'.tr,
                ValidationMessage.email: (_) => 'Must be a valid email'.tr,
              },
              onEditingComplete: (Control) => form.focus('password'),
              cursorColor: Theme.of(screen.context).indicatorColor,
              cursorHeight: 25,
              decoration: InputDecoration(
                contentPadding: EdgeInsets.zero,
                hintText:
                    'example@${dashboard.title.split(" ").first.toLowerCase()}.com',
                border: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
                enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
                errorBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Colors.green,
                )),
                focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
                disabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
                focusedErrorBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
              ),
            ),
            const Divider(
              color: Colors.transparent,
              height: 30,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'Password',
                textScaleFactor: Get.textScaleFactor,
                style: Theme.of(screen.context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(screen.context).disabledColor,
                    ),
              ),
            ),
            Obx(
              () => ReactiveTextField(
                formControlName: 'password',
                obscureText: !controller.isPasswordVisible.value,
                onEditingComplete: (control) => form.unfocus(),
                validationMessages: {
                  ValidationMessage.required: (_) =>
                      'The password must not be empty'.tr,
                  ValidationMessage.minLength: (_) =>
                      'The password must be at least 6 characters'.tr,
                  ValidationMessage.pattern: (_) =>
                      'Passowrd should be alphanumeric'.tr
                },
                cursorColor: Theme.of(screen.context).indicatorColor,
                cursorHeight: 25,
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.zero,
                  hintText: 'Enter your password',
                  suffix: IconButton(
                    onPressed: controller.isPasswordVisible.toggle,
                    icon: Icon(
                      controller.isPasswordVisible.value
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Theme.of(screen.context).disabledColor,
                    ),
                  ),
                  border: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  errorBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Colors.green,
                  )),
                  focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  disabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  focusedErrorBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                ),
              ),
            ),
            const Divider(
              color: Colors.transparent,
              height: 80,
            ),
            Center(
              child: InkWell(
                onTap: () {
                  controller.isLogingIn(false);
                  print('Forgot password');
                },
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                child: Text(
                  'Forgot Password?',
                  style:
                      Theme.of(screen.context).textTheme.titleMedium?.copyWith(
                            color: AppColors.grey,
                          ),
                ),
              ),
            ),
            const Divider(
              color: Colors.transparent,
              height: 20,
            ),
            _signInError(),
            _buildSubmitButton(screen.context),
            const Divider(
              color: Colors.transparent,
            ),
            Center(
              child: InkWell(
                onTap: () {
                  print('Trouble login');
                },
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: Divider.createBorderSide(context).copyWith(
                        color: AppColors.grey,
                      ),
                    ),
                  ),
                  child: Text(
                    'Trouble Log in?',
                    style: Theme.of(screen.context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(
                          color: AppColors.grey,
                        ),
                  ),
                ),
              ),
            ),
            const Divider(),
            Flexible(
              child: Center(
                child: AuthSocialMediaButtons(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> buildSimpleContent() {
    return [
      Text(
        "Log in",
        textScaleFactor: Get.textScaleFactor,
        style: Theme.of(screen.context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Get.isDarkMode ? Get.theme.primaryColor : Colors.black,
            ),
      ),
      const Divider(
        color: Colors.transparent,
      ),
      Text(
        "Enter below details to continue ",
        textScaleFactor: Get.textScaleFactor,
        style: Theme.of(screen.context).textTheme.titleSmall?.copyWith(
              color: Theme.of(screen.context).disabledColor,
              fontWeight: FontWeight.normal,
            ),
      ),
    ];
  }

  List<Widget> buildForgetPContent() {
    return [
      IconButton(
          onPressed: controller.isLogingIn.toggle,
          icon: const Icon(Icons.arrow_back)),
      const Divider(
        color: Colors.transparent,
      ),
      Text(
        "Forgot Password",
        textScaleFactor: Get.textScaleFactor,
        style: Theme.of(screen.context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Get.isDarkMode ? Get.theme.primaryColor : Colors.black,
            ),
      ),
      const Divider(
        color: Colors.transparent,
      ),
      Text(
        "No worries! we will send you the reset password link to your registered email",
        softWrap: true,
        textScaleFactor: Get.textScaleFactor,
        style: Theme.of(screen.context).textTheme.titleMedium?.copyWith(
              color: Theme.of(screen.context).disabledColor,
              fontWeight: FontWeight.normal,
            ),
      ),
    ];
  }

  List<Widget> buildCreateNewPContent() {
    return [
      Text(
        "Create new password",
        textScaleFactor: Get.textScaleFactor,
        style: Theme.of(screen.context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Get.isDarkMode ? Get.theme.primaryColor : Colors.black,
            ),
      ),
    ];
  }

  Widget _buildSubmitButton(BuildContext context) {
    return Center(
      child: LoadingButton(
        onPressed: controller.handleLogin,
        animate: false, // the page has its own spinner
        defaultWidget: Text(
          'Login to Continue',
          textScaleFactor: Get.textScaleFactor,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: screen.context.isDarkMode
                    ? Theme.of(context).textTheme.labelLarge?.color
                    : Theme.of(context).scaffoldBackgroundColor,
              ),
        ),
        color: Theme.of(context).primaryColor,
        type: LoadingButtonType.Elevated,
        borderRadius: 10,
        height: 56,
      ),
    );
  }

  Widget _buildResetPasswordButton(BuildContext context) {
    final RxBool _isProcessing = false.obs;
    return Obx(
      () => Center(
        child: LoadingButton(
          onPressed: () async {
            _isProcessing(true);
            controller.isCreatingNewPassword(true);
            _isProcessing(false);
          },
          defaultWidget: Text(
            'Reset Password',
            textScaleFactor: Get.textScaleFactor,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: screen.context.isDarkMode
                      ? Theme.of(context).textTheme.labelLarge?.color
                      : Theme.of(context).scaffoldBackgroundColor,
                ),
          ),
          loadingWidget: CircularProgressIndicator(
            color: Theme.of(context).indicatorColor,
          ),
          color: _isProcessing.value
              ? Colors.transparent
              : Theme.of(context).primaryColor,
          type: _isProcessing.value
              ? LoadingButtonType.Outline
              : LoadingButtonType.Elevated,
          borderRadius: 10,
          height: 56,
        ),
      ),
    );
  }

  forgotPasswordView(BuildContext context,
      {required FormGroup form, required bool isDesktop}) {
    return SizedBox(
      width: isDesktop ? screen.width * 0.4 : Get.width * 0.85,
      child: Center(
        child: Column(
          crossAxisAlignment:
              isDesktop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          mainAxisAlignment:
              isDesktop ? MainAxisAlignment.start : MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'Email Address',
                textScaleFactor: Get.textScaleFactor,
                style: Theme.of(screen.context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(screen.context).disabledColor,
                    ),
              ),
            ),
            ReactiveTextField(
              formControlName: 'email',
              validationMessages: {
                ValidationMessage.required: (_) => 'Email can not be empty'.tr,
                ValidationMessage.email: (_) => 'Must be a valid email'.tr,
              },
              onEditingComplete: (control) => form.unfocus(),
              cursorColor: Theme.of(screen.context).indicatorColor,
              cursorHeight: 25,
              decoration: InputDecoration(
                contentPadding: EdgeInsets.zero,
                hintText:
                    'example@${dashboard.title.split(" ").first.toLowerCase()}.com',
                border: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
                enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
                errorBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Colors.green,
                )),
                focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
                disabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
                focusedErrorBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                  color: Theme.of(screen.context).disabledColor,
                )),
              ),
            ),
            const Divider(
              color: Colors.transparent,
              height: 30,
            ),
            _buildResetPasswordButton(screen.context),
            const Divider(
              color: Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }

  newPasswordView(BuildContext context,
      {required FormGroup form, required bool isDesktop}) {
    return SizedBox(
      width: isDesktop ? screen.width * 0.4 : Get.width * 0.85,
      child: Center(
        child: Column(
          crossAxisAlignment:
              isDesktop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          mainAxisAlignment:
              isDesktop ? MainAxisAlignment.start : MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'Enter new password',
                textScaleFactor: Get.textScaleFactor,
                style: Theme.of(screen.context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(screen.context).disabledColor,
                    ),
              ),
            ),
            Obx(
              () => ReactiveTextField(
                formControlName: 'password',
                obscureText: !controller.isPasswordVisible.value,
                onEditingComplete: (control) => form.focus("confirm_password"),
                validationMessages: {
                  ValidationMessage.required: (_) =>
                      "The password must not be empty".tr,
                  ValidationMessage.minLength: (_) =>
                      "The password must be at least 6 characters".tr,
                  ValidationMessage.pattern: (_) =>
                      "Password should be alphanumeric".tr,
                },
                cursorColor: Theme.of(screen.context).indicatorColor,
                cursorHeight: 25,
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.zero,
                  hintText: 'Enter your password',
                  suffix: IconButton(
                    onPressed: controller.isPasswordVisible.toggle,
                    icon: Icon(
                      controller.isPasswordVisible.value
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Theme.of(screen.context).disabledColor,
                    ),
                  ),
                  border: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  errorBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Colors.green,
                  )),
                  focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  disabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  focusedErrorBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                ),
              ),
            ),
            const Divider(
              color: Colors.transparent,
              height: 20,
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'Re-enter password',
                textScaleFactor: Get.textScaleFactor,
                style: Theme.of(screen.context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(screen.context).disabledColor,
                    ),
              ),
            ),
            Obx(
              () => ReactiveTextField(
                formControlName: 'confirm_password',
                obscureText: !controller.isPasswordVisible.value,
                onEditingComplete: (control) => form.unfocus(),
                validationMessages: {
                  ValidationMessage.required: (_) =>
                      'The password must not be empty'.tr,
                  ValidationMessage.minLength: (_) =>
                      'The password must be at least 6 characters'.tr,
                  ValidationMessage.pattern: (_) =>
                      'Passowrd should be alphanumeric'.tr,
                },
                cursorColor: Theme.of(screen.context).indicatorColor,
                cursorHeight: 25,
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.zero,
                  hintText: 'Enter your password',
                  suffix: IconButton(
                    onPressed: controller.isPasswordVisible.toggle,
                    icon: Icon(
                      controller.isPasswordVisible.value
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Theme.of(screen.context).disabledColor,
                    ),
                  ),
                  border: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  errorBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Colors.green,
                  )),
                  focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  disabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                  focusedErrorBorder: UnderlineInputBorder(
                      borderSide: BorderSide(
                    color: Theme.of(screen.context).disabledColor,
                  )),
                ),
              ),
            ),
            const Divider(
              color: Colors.transparent,
              height: 20,
            ),
            _buildContinueButton(screen.context),
            const Divider(
              color: Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }

  _buildContinueButton(BuildContext context) {
    final RxBool _isProcessing = false.obs;
    return Obx(
      () => Center(
        child: LoadingButton(
          onPressed: () async {
            _isProcessing(true);
            controller.isCreatingNewPassword(false);
            controller.isLogingIn(true);
            _isProcessing(false);
          },
          defaultWidget: Text(
            'Continue',
            textScaleFactor: Get.textScaleFactor,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: screen.context.isDarkMode
                      ? Theme.of(context).textTheme.labelLarge?.color
                      : Theme.of(context).scaffoldBackgroundColor,
                ),
          ),
          loadingWidget: CircularProgressIndicator(
            color: Theme.of(context).indicatorColor,
          ),
          color: _isProcessing.value
              ? Colors.transparent
              : Theme.of(context).primaryColor,
          type: _isProcessing.value
              ? LoadingButtonType.Outline
              : LoadingButtonType.Elevated,
          borderRadius: 10,
          height: 56,
        ),
      ),
    );
  }
}
