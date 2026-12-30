import 'package:flutter_test/flutter_test.dart';
import 'package:vdsadmin/models/UserType.dart';
import 'package:vdsadmin/services/session_rules.dart';

void main() {
  test('a saved id alone is not a sign-in', () {
    expect(SessionRules.isSignedIn(savedUid: 'a', firebaseUid: null), isFalse);
    expect(SessionRules.isSignedIn(savedUid: null, firebaseUid: null), isFalse);
  });

  test('the saved id must belong to the live session', () {
    expect(SessionRules.isSignedIn(savedUid: 'a', firebaseUid: 'b'), isFalse);
    expect(SessionRules.isSignedIn(savedUid: null, firebaseUid: 'b'), isFalse);
    expect(SessionRules.isSignedIn(savedUid: 'b', firebaseUid: 'b'), isTrue);
  });

  test('only staff roles can use the panel', () {
    final Iterable<UserType> allowed = UserType.values.where(SessionRules.canUsePanel);
    expect(allowed, unorderedEquals(<UserType>[
      UserType.ADMIN,
      UserType.COUNTRY_HEAD,
      UserType.MERCHANT,
      UserType.SHOP_ADMIN,
      UserType.AFFILIATES,
    ]));
    expect(SessionRules.canUsePanel(null), isFalse);
  });
}
