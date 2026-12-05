import 'package:flutter/material.dart';
import 'package:productionflow/core/widgets/form_text_field.dart';
import 'package:productionflow/features/auth/auth_validators.dart';

/// The fields of the login form; the name is asked only when registering.
class LoginFields extends StatelessWidget {
  const LoginFields({
    super.key,
    required this.name,
    required this.email,
    required this.password,
    required this.register,
    required this.onSubmit,
  });

  final TextEditingController name;
  final TextEditingController email;
  final TextEditingController password;
  final bool register;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      // The keys keep each field's state (its error, whether it was touched)
      // with that field when the name appears above: without them Flutter
      // matches by position and the email would show the password's error.
      if (register)
        FormTextField(
          key: const ValueKey('name'),
          controller: name,
          label: 'Your name',
          validator: AuthValidators.name,
        ),
      FormTextField(
        key: const ValueKey('email'),
        controller: email,
        label: 'Email',
        keyboardType: TextInputType.emailAddress,
        validator: AuthValidators.email,
      ),
      FormTextField(
        key: const ValueKey('password'),
        controller: password,
        label: 'Password',
        obscure: true,
        action: TextInputAction.done,
        validator: register
            ? AuthValidators.newPassword
            : AuthValidators.password,
        onSubmitted: (_) => onSubmit(),
      ),
    ],
  );
}
