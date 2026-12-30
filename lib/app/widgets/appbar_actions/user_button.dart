import 'package:bot_toast/bot_toast.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';

import '../../../services/auth_service.dart';
import '../../../themes/app_theme.dart';
import '../../../services/data_service.dart';
import '../components/metric_card.dart';
import 'update_profile_dialog.dart';

class AppBarUserButton extends GetResponsiveView {
  AppBarUserButton({Key? key}) : super(key: key);

  static String _initials(String text) {
    final List<String> parts =
        text.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    screen.context = context;

    final AuthService _authService = AuthService.to;
    return DropdownButtonHideUnderline(
      child: DropdownButton2(
        customButton: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Obx(() {
            if (_authService.user.value == null) {
              return const SkeletonBar(width: 120, height: 36, radius: 18);
            }
            final String name = _authService.user.value?.fullname ?? '';
            final String role = _authService.user.value?.roleLabel ?? '';
            final String? photo = _authService.user.value?.img_token;
            // Initials unless the person has actually uploaded a photo -
            // this used to fall back to the same Unsplash stock portrait
            // for every account, which put a stranger's face on the panel.
            final Widget avatar = CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.brandSoft,
              foregroundImage: (photo != null && photo.isNotEmpty)
                  ? CachedNetworkImageProvider(photo)
                  : null,
              child: Text(
                _initials(name),
                style: AppText.bodySmall.copyWith(
                  color: AppColors.brandDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
            final Widget label = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  screen.isPhone ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              children: [
                Text(
                  name,
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.black,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                Text(
                  role,
                  style: AppText.caption.copyWith(color: AppColors.grey, height: 1.3),
                ),
              ],
            );
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: screen.isPhone
                  ? [avatar, const SizedBox(width: 12), label]
                  : [
                      label,
                      const SizedBox(width: 12),
                      avatar,
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.grey),
                      const SizedBox(width: 8),
                    ],
            );
          }),
        ),
        items: [
          DropdownMenuItem<String>(
            value: "Update Profile".tr,
            child: Text(
              "Update Profile".tr,
              textScaleFactor: Get.textScaleFactor,
              style: DefaultTextStyle.of(context).style,
            ),
          ),
          DropdownMenuItem<String>(
            value: "Delete Account".tr,
            child: Text(
              "Delete Account".tr,
              textScaleFactor: Get.textScaleFactor,
              style: DefaultTextStyle.of(context).style.copyWith(color: Colors.red),
            ),
          ),
          DropdownMenuItem<String>(
            value: "Logout".tr,
            child: Text(
              "Logout".tr,
              textScaleFactor: Get.textScaleFactor,
              style: DefaultTextStyle.of(context).style,
            ),
          ),
        ],
        onChanged: (String? value) async {
          if ((value ?? '') == "Update Profile".tr) {
            Get.dialog(
              AlertDialog(
                content: SizedBox(
                  width: Get.width * 0.4,
                  child: const UpdateProfileDialog(),
                ),
              ),
            );
          } else if ((value ?? '') == "Delete Account".tr) {
            await _confirmDeleteAccount(context);
          } else if ((value ?? '') == "Logout".tr) {
            FlutterDashboardController.to.isScreenLoading(true);
            await DataService.to.CreateLogs(action: "User Logged out");
            await AuthService.to.logout();
            FlutterDashboardController.to.isScreenLoading(false);
          }
        },
      ),
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text('Delete account?'.tr),
        content: Text(
          'This permanently deletes your profile and sign-in, and switches off '
                  'any shop you own so customers no longer see it. This cannot be undone.'
              .tr,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text('Delete'.tr),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    FlutterDashboardController.to.isScreenLoading(true);
    try {
      final bool deleted = await AuthService.to.deleteAccount();
      if (deleted) {
        BotToast.showText(text: 'Your account has been deleted.'.tr);
      } else {
        BotToast.showText(
          text: 'For your security, please sign in again, then delete your account.'.tr,
          duration: const Duration(seconds: 4),
        );
        await AuthService.to.logout();
      }
    } catch (e) {
      Get.log('Account deletion failed: $e');
      BotToast.showText(text: 'Could not delete your account. Please try again.'.tr);
    } finally {
      FlutterDashboardController.to.isScreenLoading(false);
    }
  }
}
