import 'dart:async';

import 'package:flutter/material.dart';
import 'package:productionflow/core/widgets/busy_button.dart';
import 'package:productionflow/features/auth/auth_model.dart';
import 'package:productionflow/features/auth/widgets/login_error.dart';
import 'package:productionflow/features/auth/widgets/login_fields.dart';
import 'package:provider/provider.dart';

/// Sign in, or create an account: one form with a switch between the two.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final form = _form.currentState;
    if (form == null || !form.validate()) return;
    final auth = context.read<AuthModel>();
    final email = _email.text.trim();
    // Nothing happens after the request here: the auth gate in App sees
    // signedIn change and opens the app.
    unawaited(
      _register
          ? auth.register(_name.text.trim(), email, _password.text)
          : auth.login(email, _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthModel>();
    final error = auth.error;
    return Scaffold(
      body: SafeArea(
        child: Center(
          // Scrolls, so the button stays reachable above the keyboard.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'ProductionFlow',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(_register ? 'Create an account' : 'Sign in'),
                  const SizedBox(height: 16),
                  LoginFields(
                    name: _name,
                    email: _email,
                    password: _password,
                    register: _register,
                    onSubmit: _submit,
                  ),
                  const SizedBox(height: 16),
                  if (error != null) LoginError(error: error),
                  BusyButton(
                    busy: auth.busy,
                    label: _register ? 'Create account' : 'Sign in',
                    onPressed: _submit,
                  ),
                  TextButton(
                    onPressed: auth.busy
                        ? null
                        : () => setState(() => _register = !_register),
                    child: Text(
                      _register
                          ? 'I already have an account'
                          : 'Create an account',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
