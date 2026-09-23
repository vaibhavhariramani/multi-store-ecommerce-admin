import 'package:flutter/material.dart';
import 'package:flutter_dashboard/flutter_dashboard.dart';

import '../../models/UserType.dart';
import '../../services/auth_service.dart';
import '../../themes/app_theme.dart';

/// The sidebar's brand block. Replaces a bare `DrawerHeader` (which drew
/// Material's default 1px divider under a centred logo, in a box sized
/// for a phone drawer) with a compact lockup that also says which
/// account and role you're signed in as - the panel is multi-tenant and
/// role-scoped, so "who am I right now" belongs where you always see it
/// rather than buried behind the avatar menu.
class CustomDrawerHeader extends FlutterDashboardDrawerHeaderDelegate {
  @override
  double get height => Get.context!.isPhone ? 104 : 116;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.lg),
      decoration: BoxDecoration(
        color: Theme.of(context).drawerTheme.backgroundColor,
        border: Border(bottom: BorderSide(color: _borderColor(context))),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Obx(() {
              final String role = _roleLabel(AuthService.to.userType.value);
              final String name = AuthService.to.user.value?.fullname ?? '';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Local Bazaar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.cardTitle.copyWith(
                      fontSize: 15,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name.isEmpty ? role : '$role · $name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: AppColors.grey),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Color _borderColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? AppSurfaces.borderDark
          : AppSurfaces.border;

  /// Mirrors the role names used elsewhere in the panel, in the wording a
  /// person would actually say rather than the enum's SCREAMING_CASE.
  String _roleLabel(UserType type) {
    switch (type) {
      case UserType.ADMIN:
        return 'Super Admin';
      case UserType.COUNTRY_HEAD:
        return 'Country Head';
      case UserType.MERCHANT:
        return 'Region Admin';
      case UserType.SHOP_ADMIN:
        return 'Shop Admin';
      case UserType.AFFILIATES:
        return 'Affiliate';
      case UserType.RIDER:
        return 'Rider';
      case UserType.CUSTOMER:
        return 'Customer';
    }
  }
}
