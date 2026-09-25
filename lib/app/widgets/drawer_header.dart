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
  double get height => Get.context!.isPhone ? 132 : 144;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppInk.base,
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xff5FD3A5), AppColors.brandDeep],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brand.withOpacity(0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 19),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                'Local Bazaar',
                style: AppText.cardTitle.copyWith(
                  fontSize: 15.5,
                  color: AppInk.textStrong,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Who is signed in, and as what - the panel is role-scoped, so
          // this belongs where it is always visible.
          Obx(() {
            final String role = _roleLabel(AuthService.to.userType.value);
            final String name = AuthService.to.user.value?.fullname ?? '';
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppInk.raised,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppInk.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.brand.withOpacity(0.18),
                    child: Text(
                      _initials(name.isEmpty ? role : name),
                      style: AppText.caption.copyWith(
                        color: AppColors.brand,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name.isEmpty ? role : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodySmall.copyWith(
                            color: AppInk.textStrong,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                        if (name.isNotEmpty)
                          Text(
                            role,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(color: AppInk.textMuted, height: 1.3),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _initials(String text) {
    final List<String> parts =
        text.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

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
