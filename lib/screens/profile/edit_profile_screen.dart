import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/db.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AuthProvider _auth = context.read<AuthProvider>();
  late final _name = TextEditingController(text: _auth.displayName);
  late final _phone = TextEditingController(text: _auth.profile?.phone ?? '');
  late final _email = TextEditingController(
    text: _auth.profile?.email ?? _auth.user?.email ?? '',
  );
  bool _saving = false;
  bool _sendingReset = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final uid = _auth.uid;
    if (uid == null) return;

    setState(() => _saving = true);
    final error = await runSafely(() async {
      await UserService.updateProfile(
        uid: uid,
        name: _name.text.trim(),
        phone: _phone.text.trim(),
      );
      await _auth.user?.updateDisplayName(_name.text.trim());
    });
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      showMessage(context, error, error: true);
    } else {
      showMessage(context, 'Profile updated');
      Navigator.of(context).pop();
    }
  }

  Future<void> _changePassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) return;
    setState(() => _sendingReset = true);
    final error = await _auth.sendPasswordReset(email);
    if (!mounted) return;
    setState(() => _sendingReset = false);
    showMessage(
      context,
      error ?? 'We sent a password reset link to $email',
      error: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Center(
              child: InitialsAvatar(
                text: initials(_name.text.isEmpty ? '?' : _name.text),
                seed: _name.text,
                size: 92,
              ),
            ),
            const SizedBox(height: 28),
            AppTextField(
              controller: _name,
              label: 'Full name',
              icon: Icons.person_outline_rounded,
              validator: (v) => validateRequired(v, 'your name'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _phone,
              label: 'Phone',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: validatePhone,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _email,
              label: 'Email (cannot be changed)',
              icon: Icons.mail_outline_rounded,
              enabled: false,
            ),
            const SizedBox(height: 28),
            AppButton(
              label: 'Save changes',
              loading: _saving,
              onPressed: _save,
            ),
            const SizedBox(height: 12),
            AppButton(
              label: 'Change password',
              icon: Icons.lock_reset_rounded,
              outlined: true,
              loading: _sendingReset,
              onPressed: _changePassword,
            ),
            const SizedBox(height: 10),
            Text(
              "We'll email you a secure link to set a new password.",
              textAlign: TextAlign.center,
              style: AppTheme.body(12.5, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
