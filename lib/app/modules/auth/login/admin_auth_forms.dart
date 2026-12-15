import 'package:reactive_forms/reactive_forms.dart';

import '../../../../constants/constants.dart';

/// Sign-in form. Only checks that both fields are filled and the email is
/// well-formed: the password strength rule belongs on screens that *set* a
/// password. Applying it here (as before) locked out any existing account
/// whose password predates the rule, e.g. one with no digit in it.
FormGroup buildAdminLoginForm() => FormGroup(<String, AbstractControl<Object?>>{
      'email': FormControl<String>(validators: <Validator<dynamic>>[
        Validators.required,
        Validators.email,
      ]),
      'password': FormControl<String>(validators: <Validator<dynamic>>[
        Validators.required,
      ]),
    });

/// "Create a new password" form: strong password, typed twice.
FormGroup buildNewPasswordForm() => FormGroup(
      <String, AbstractControl<Object?>>{
        'email': FormControl<String>(validators: <Validator<dynamic>>[
          Validators.required,
          Validators.email,
        ]),
        'password': FormControl<String>(validators: <Validator<dynamic>>[
          Validators.required,
          Validators.minLength(6),
          Validators.pattern(passwordPattern),
        ]),
        'confirm_password': FormControl<String>(validators: <Validator<dynamic>>[
          Validators.required,
        ]),
      },
      validators: <Validator<dynamic>>[
        Validators.mustMatch('password', 'confirm_password'),
      ],
    );
