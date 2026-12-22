import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vdsadmin/services/account_deletion.dart';

void main() {
  test('switches off the owner\'s shops and deletes only their profile', () async {
    final FakeFirebaseFirestore db = FakeFirebaseFirestore();
    await db.collection('Users').doc('a1').set({'userType': 'SHOP_ADMIN'});
    await db.collection('Users').doc('a2').set({'userType': 'SHOP_ADMIN'});
    await db.collection('Shops').doc('s1').set({'shopAdmin': 'a1', 'isactive': true});
    await db.collection('Shops').doc('s2').set({'shopAdmin': 'a2', 'isactive': true});

    final List<String> off = await AccountDeletion(db).deleteUserData('a1');

    expect(off, <String>['s1']);
    expect((await db.collection('Shops').doc('s1').get()).data()!['isactive'], isFalse);
    expect((await db.collection('Shops').doc('s2').get()).data()!['isactive'], isTrue);
    expect((await db.collection('Users').doc('a1').get()).exists, isFalse);
    expect((await db.collection('Users').doc('a2').get()).exists, isTrue);
  });

  test('needs a sign-in from the last five minutes', () {
    final DateTime now = DateTime(2026, 12, 22, 12);
    expect(AccountDeletion.signedInRecently(now.subtract(const Duration(minutes: 1)), now: now), isTrue);
    expect(AccountDeletion.signedInRecently(now.subtract(const Duration(minutes: 30)), now: now), isFalse);
    expect(AccountDeletion.signedInRecently(null, now: now), isFalse);
  });
}
