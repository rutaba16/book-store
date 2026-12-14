import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';
import 'auth_header.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  /// When true the screen closes itself after a successful login
  /// and returns `true` to whoever opened it.
  final bool closeOnSuccess;

  const LoginScreen({super.key, this.closeOnSuccess = true});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _done() {
    showMessage(context, 'Welcome back!');
    if (widget.closeOnSuccess) Navigator.of(context).pop(true);
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final error = await context.read<AuthProvider>().login(
      _email.text,
      _password.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      showMessage(context, error, error: true);
    } else {
      _done();
    }
  }

  Future<void> _google() async {
    setState(() => _googleLoading = true);
    final error = await context.read<AuthProvider>().signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);

    if (error != null) {
      showMessage(context, error, error: true);
    } else {
      _done();
    }
  }

  Future<void> _openRegister() async {
    final registered = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const RegisterScreen()));
    if (registered == true && mounted && widget.closeOnSuccess) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _loading || _googleLoading;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            const AuthHeader(
              title: 'Welcome back',
              subtitle: 'Log in to continue your reading journey.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppTextField(
                        controller: _email,
                        label: 'Email',
                        hint: 'you@example.com',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: validateEmail,
                      ),
                      const SizedBox(height: 18),
                      AppTextField(
                        controller: _password,
                        label: 'Password',
                        hint: 'Your password',
                        icon: Icons.lock_outline_rounded,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        validator: validatePassword,
                        onSubmitted: (_) => _login(),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: busy
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ForgotPasswordScreen(
                                      initialEmail: _email.text,
                                    ),
                                  ),
                                ),
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      AppButton(
                        label: 'Log in',
                        loading: _loading,
                        onPressed: busy ? null : _login,
                      ),
                      const SizedBox(height: 22),
                      const OrDivider(),
                      const SizedBox(height: 22),
                      GoogleButton(
                        loading: _googleLoading,
                        onPressed: busy ? null : _google,
                      ),
                      const SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an account?",
                            style: AppTheme.body(14, color: AppColors.muted),
                          ),
                          TextButton(
                            onPressed: busy ? null : _openRegister,
                            child: const Text('Sign up'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
