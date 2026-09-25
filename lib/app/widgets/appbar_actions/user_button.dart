import 'package:cached_network_image/cached_network_image.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';

import '../../../services/auth_service.dart';
import '../../../themes/app_theme.dart';
import '../../../services/data_service.dart';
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
}
