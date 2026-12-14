import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/db.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';

/// Saved payment methods. For safety we keep only the last 4 digits of a
/// card – a real payment gateway would handle the full details.
class PaymentMethodsScreen extends StatelessWidget {
  const PaymentMethodsScreen({super.key});

  Future<void> _save(
    BuildContext context,
    List<PaymentMethod> list,
    String okText,
  ) async {
    final uid = context.read<AuthProvider>().uid;
    if (uid == null) return;
    final error = await runSafely(
      () => UserService.savePaymentMethods(uid, list),
    );
    if (!context.mounted) return;
    showMessage(context, error ?? okText, error: error != null);
  }

  Future<void> _add(BuildContext context, List<PaymentMethod> current) async {
    final result = await showModalBottomSheet<PaymentMethod>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _PaymentForm(),
    );
    if (result == null || !context.mounted) return;
    await _save(context, [...current, result], 'Payment method added');
  }

  @override
  Widget build(BuildContext context) {
    final methods =
        context.watch<AuthProvider>().profile?.paymentMethods ??
        const <PaymentMethod>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Payment methods')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _add(context, methods),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add method'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          const _MethodCard(
            method: PaymentMethod.cashOnDelivery,
            builtIn: true,
          ),
          for (final m in methods)
            _MethodCard(
              method: m,
              onDelete: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'Remove ${m.title}?',
                  message: 'You can add it again any time.',
                  confirmText: 'Remove',
                  danger: true,
                );
                if (ok && context.mounted) {
                  _save(
                    context,
                    methods.where((x) => x.id != m.id).toList(),
                    'Payment method removed',
                  );
                }
              },
              onMakeDefault: m.isDefault
                  ? null
                  : () => _save(
                      context,
                      methods
                          .map((x) => x.copyWith(isDefault: x.id == m.id))
                          .toList(),
                      'Default payment method changed',
                    ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 18,
                color: AppColors.success,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'We never store full card numbers or PINs.',
                  style: AppTheme.body(12.5, color: AppColors.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  final PaymentMethod method;
  final bool builtIn;
  final VoidCallback? onDelete;
  final VoidCallback? onMakeDefault;

  const _MethodCard({
    required this.method,
    this.builtIn = false,
    this.onDelete,
    this.onMakeDefault,
  });

  @override
  Widget build(BuildContext context) {
    final isCard = method.type == 'Card';
    final colors = isCard
        ? const [Color(0xFF1F3A5F), Color(0xFF3D5A80)]
        : builtIn
        ? const [Color(0xFF2A9D8F), Color(0xFF21867A)]
        : const [Color(0xFFE76F51), Color(0xFFC85A3F)];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCard
                    ? Icons.credit_card_rounded
                    : builtIn
                    ? Icons.payments_rounded
                    : Icons.account_balance_wallet_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Text(
                method.type,
                style: AppTheme.body(
                  13,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              if (method.isDefault)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Default',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (!builtIn)
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: Colors.white,
                  ),
                  onSelected: (v) {
                    if (v == 'default') onMakeDefault?.call();
                    if (v == 'delete') onDelete?.call();
                  },
                  itemBuilder: (_) => [
                    if (onMakeDefault != null)
                      const PopupMenuItem(
                        value: 'default',
                        child: Text('Set as default'),
                      ),
                    const PopupMenuItem(value: 'delete', child: Text('Remove')),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            method.title,
            style: AppTheme.body(
              19,
              weight: FontWeight.w800,
              color: Colors.white,
            ).copyWith(letterSpacing: 1.2),
          ),
          const SizedBox(height: 4),
          Text(
            method.subtitle,
            style: AppTheme.body(
              13,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentForm extends StatefulWidget {
  const _PaymentForm();

  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  final _formKey = GlobalKey<FormState>();
  final _holder = TextEditingController();
  final _number = TextEditingController(); // card number or wallet phone
  final _expiry = TextEditingController();
  String _type = 'Card';

  static const _types = ['Card', 'JazzCash', 'EasyPaisa'];

  @override
  void dispose() {
    _holder.dispose();
    _number.dispose();
    _expiry.dispose();
    super.dispose();
  }

  String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final digits = _digits(_number.text);
    final last4 = digits.substring(digits.length - 4);
    final id = DateTime.now().millisecondsSinceEpoch.toString();

    final PaymentMethod method;
    if (_type == 'Card') {
      final brand = digits.startsWith('4')
          ? 'Visa'
          : digits.startsWith('5')
          ? 'Mastercard'
          : 'Card';
      method = PaymentMethod(
        id: id,
        type: 'Card',
        title: '$brand •••• $last4',
        subtitle: '${_holder.text.trim()} · Expires ${_expiry.text.trim()}',
      );
    } else {
      method = PaymentMethod(
        id: id,
        type: _type,
        title: '$_type •••• $last4',
        subtitle: _holder.text.trim(),
      );
    }
    Navigator.of(context).pop(method);
  }

  @override
  Widget build(BuildContext context) {
    final isCard = _type == 'Card';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add payment method', style: AppTheme.heading(22)),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final t in _types)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(t),
                        selected: _type == t,
                        showCheckmark: false,
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.border),
                        labelStyle: TextStyle(
                          color: _type == t ? Colors.white : AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _type = t),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _holder,
                label: isCard ? 'Name on card' : 'Account holder name',
                textInputAction: TextInputAction.next,
                validator: (v) => validateRequired(v, 'the name'),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _number,
                label: isCard ? 'Card number' : 'Mobile account number',
                hint: isCard ? '4242 4242 4242 4242' : '03xx xxxxxxx',
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final d = _digits(v ?? '');
                  if (isCard && (d.length < 12 || d.length > 19)) {
                    return 'Please enter a valid card number';
                  }
                  if (!isCard && (d.length < 10 || d.length > 13)) {
                    return 'Please enter a valid mobile number';
                  }
                  return null;
                },
              ),
              if (isCard) ...[
                const SizedBox(height: 14),
                AppTextField(
                  controller: _expiry,
                  label: 'Expiry (MM/YY)',
                  hint: '08/28',
                  keyboardType: TextInputType.datetime,
                  validator: (v) {
                    final ok = RegExp(r'^(0[1-9]|1[0-2])\/\d{2}$')
                        .hasMatch(v?.trim() ?? '');
                    return ok ? null : 'Use the format MM/YY';
                  },
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Only the last 4 digits are saved.',
                style: AppTheme.body(12.5, color: AppColors.muted),
              ),
              const SizedBox(height: 18),
              AppButton(label: 'Save', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
