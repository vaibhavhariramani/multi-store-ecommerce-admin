import 'package:cloud_firestore/cloud_firestore.dart';

/// What happens when someone deletes their admin-panel account.
///
/// Shops they own are switched off (`isactive: false`) so they disappear
/// from the customer app straight away; the platform operator removes them
/// for good later, as the privacy policy says. Then their profile document
/// `Users/{uid}` is deleted, and the caller deletes the sign-in.
class AccountDeletion {
  AccountDeletion(this._firestore);

  final FirebaseFirestore _firestore;

  /// Firebase only lets a user delete their sign-in shortly after signing in.
  static const Duration recentSignInWindow = Duration(minutes: 5);

  /// True when [lastSignIn] is recent enough for Firebase to accept the
  /// delete, so nothing is removed before a delete that would then fail.
  static bool signedInRecently(DateTime? lastSignIn, {DateTime? now}) {
    if (lastSignIn == null) return false;
    final DateTime current = now ?? DateTime.now();
    return current.difference(lastSignIn) < recentSignInWindow;
  }

  /// Switches off the user's shops and deletes their profile. Returns the
  /// ids of the shops that were switched off.
  Future<List<String>> deleteUserData(String uid) async {
    final QuerySnapshot<Map<String, dynamic>> shops = await _firestore
        .collection('Shops')
        .where('shopAdmin', isEqualTo: uid)
        .get();
    final List<String> deactivated = <String>[];
    for (final QueryDocumentSnapshot<Map<String, dynamic>> shop in shops.docs) {
      await shop.reference.update(<String, dynamic>{'isactive': false});
      deactivated.add(shop.id);
    }
    await _firestore.collection('Users').doc(uid).delete();
    return deactivated;
  }
}
