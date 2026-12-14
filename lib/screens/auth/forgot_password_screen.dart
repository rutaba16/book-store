import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';
import 'auth_header.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _loading = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final error = await context.read<AuthProvider>().sendPasswordReset(
      _email.text,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _sent = error == null;
    });
    if (error != null) showMessage(context, error, error: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            const AuthHeader(
              title: 'Reset password',
              subtitle: "We'll email you a link to set a new password.",
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _sent ? _sentView() : _formView(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formView() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _email,
            label: 'Email',
            hint: 'you@example.com',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: validateEmail,
            onSubmitted: (_) => _send(),
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'Send reset link',
            loading: _loading,
            onPressed: _send,
          ),
        ],
      ),
    );
  }

  Widget _sentView() {
    return Column(
      key: const ValueKey('sent'),
      children: [
        const SizedBox(height: 12),
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.mark_email_read_rounded,
            size: 46,
            color: AppColors.success,
          ),
        ),
        const SizedBox(height: 20),
        Text('Check your inbox', style: AppTheme.heading(24)),
        const SizedBox(height: 8),
        Text(
          'If an account exists for ${_email.text.trim()}, a reset link is on '
          'its way. Also check your spam folder.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, height: 1.5),
        ),
        const SizedBox(height: 28),
        AppButton(
          label: 'Back to login',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
