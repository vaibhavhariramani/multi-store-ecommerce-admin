import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../services/auth_service.dart';

/// Handles brand-new shop-owner sign-up: creates the Firebase Auth account
/// with a generated temporary password, creates the matching `Users` doc
/// (userType: SHOP_ADMIN — the only role firestore.rules lets a
/// self-registering user grant themselves), emails the temp password via
/// the Trigger Email extension, and signs the session in so onboarding can
/// continue immediately.
class SignUpController extends GetxController {
  final RxBool isSubmitting = false.obs;
  final RxString errorMessage = ''.obs;

  String _generateTempPassword() {
    const String chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#%';
    final Random random = Random.secure();
    return List.generate(12, (_) => chars[random.nextInt(chars.length)]).join();
  }

  /// Returns null on success, or an error message.
  Future<String?> signUp({
    required String businessName,
    required String ownerName,
    required String email,
    required String phone,
  }) async {
    isSubmitting(true);
    errorMessage('');
    final String tempPassword = _generateTempPassword();
    try {
      final UserCredential credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: tempPassword,
      );
      final String uid = credential.user!.uid;

      await FirebaseFirestore.instance.collection('Users').doc(uid).set({
        'id': uid,
        'fullname': ownerName,
        'email': email,
        'phone': phone,
        'userType': 'SHOP_ADMIN',
        'businessName': businessName,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Populates AuthService.user and the cached session token the same
      // way an ordinary login does (AuthService.checkUser), so the rest of
      // the app (including main.dart's routing gate) sees this as a real,
      // logged-in session from this point on.
      await AuthService.to.checkUser(email: email, userData: credential.user.obs);

      await FirebaseFirestore.instance.collection('mail').add({
        'to': [email],
        'message': {
          'subject': 'Your Local Bazaar temporary password',
          'html': '''
            <p>Hi $ownerName,</p>
            <p>Your Local Bazaar account has been created. Your temporary password is:</p>
            <p style="font-size:18px;font-weight:bold;">$tempPassword</p>
            <p>You'll be asked to set a new password as the first step of setting up your store.</p>
          ''',
        },
      });

      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Could not create your account.';
    } catch (e) {
      return 'Something went wrong: $e';
    } finally {
      isSubmitting(false);
    }
  }
}
