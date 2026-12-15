import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:vdsadmin/app/modules/auth/login/admin_auth_forms.dart';

void main() {
  group('Admin sign-in form', () {
    late FormGroup form;
    setUp(() => form = buildAdminLoginForm());

    test('needs both email and password', () {
      expect(form.valid, isFalse);
      form.control('email').value = 'owner@example.com';
      expect(form.valid, isFalse);
      form.control('password').value = 'anything';
      expect(form.valid, isTrue);
    });

    test('rejects a malformed email', () {
      form.control('email').value = 'owner@';
      form.control('password').value = 'pass1234';
      expect(form.valid, isFalse);
    });

    test('does not apply the new-password strength rule to existing passwords', () {
      form.control('email').value = 'owner@example.com';
      form.control('password').value = 'lettersonly';
      expect(form.valid, isTrue);
    });
  });

  group('New password form', () {
    late FormGroup form;
    setUp(() {
      form = buildNewPasswordForm();
      form.control('email').value = 'owner@example.com';
    });

    test('accepts a strong password typed twice', () {
      form.control('password').value = 'shop2026';
      form.control('confirm_password').value = 'shop2026';
      expect(form.valid, isTrue);
    });

    test('rejects weak passwords', () {
      for (final String weak in <String>['abc12', 'abcdefgh', '12345678']) {
        form.control('password').value = weak;
        form.control('confirm_password').value = weak;
        expect(form.valid, isFalse, reason: weak);
      }
    });

    test('rejects a confirmation that does not match', () {
      form.control('password').value = 'shop2026';
      form.control('confirm_password').value = 'shop2027';
      expect(form.valid, isFalse);
    });
  });
}
