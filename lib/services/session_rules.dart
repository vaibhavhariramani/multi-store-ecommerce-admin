import '../models/UserType.dart';

/// The two checks that decide whether someone is signed in to this panel.
class SessionRules {
  const SessionRules._();

  /// The id saved on the device only counts while Firebase Auth holds a live
  /// session for that same account. On its own it outlives an expired,
  /// revoked or replaced session.
  static bool isSignedIn({String? savedUid, String? firebaseUid}) =>
      firebaseUid != null && savedUid == firebaseUid;

  /// Roles this panel has pages for. Customers and riders have their own
  /// apps, and a missing role means there is no usable profile.
  static bool canUsePanel(UserType? role) {
    switch (role) {
      case UserType.ADMIN:
      case UserType.COUNTRY_HEAD:
      case UserType.MERCHANT:
      case UserType.SHOP_ADMIN:
      case UserType.AFFILIATES:
        return true;
      case UserType.CUSTOMER:
      case UserType.RIDER:
      case null:
        return false;
    }
  }
}
