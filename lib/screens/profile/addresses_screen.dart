import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/db.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';

/// Manage shipping addresses. With [selectMode] tapping an address
/// returns it (used on the checkout screen).
class AddressesScreen extends StatelessWidget {
  final bool selectMode;
  const AddressesScreen({super.key, this.selectMode = false});

  Future<void> _save(
    BuildContext context,
    List<Address> list,
    String okText,
  ) async {
    final uid = context.read<AuthProvider>().uid;
    if (uid == null) return;
    final error = await runSafely(() => UserService.saveAddresses(uid, list));
    if (!context.mounted) return;
    showMessage(context, error ?? okText, error: error != null);
  }

  Future<void> _addOrEdit(
    BuildContext context,
    List<Address> current, [
    Address? editing,
  ]) async {
    final result = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddressForm(
        existing: editing,
        defaultName: context.read<AuthProvider>().displayName,
        defaultPhone: context.read<AuthProvider>().profile?.phone ?? '',
      ),
    );
    if (result == null || !context.mounted) return;

    final list = [...current];
    final index = list.indexWhere((a) => a.id == result.id);
    if (index >= 0) {
      list[index] = result;
    } else {
      list.add(result);
    }
    // If this one is the new default, un-default the others.
    final fixed = result.isDefault
        ? list.map((a) => a.copyWith(isDefault: a.id == result.id)).toList()
        : list;
    await _save(
      context,
      fixed,
      editing == null ? 'Address added' : 'Address updated',
    );
  }

  @override
  Widget build(BuildContext context) {
    final addresses =
        context.watch<AuthProvider>().profile?.addresses ?? const <Address>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(selectMode ? 'Choose address' : 'Shipping addresses'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _addOrEdit(context, addresses),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add address'),
      ),
      body: addresses.isEmpty
          ? const EmptyState(
              icon: Icons.location_off_outlined,
              title: 'No addresses yet',
              message: 'Add an address so we know where to deliver your books.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              itemCount: addresses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final a = addresses[i];
                return SoftCard(
                  onTap: selectMode
                      ? () => Navigator.of(context).pop(a)
                      : () => _addOrEdit(context, addresses, a),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            a.label == 'Office'
                                ? Icons.work_outline_rounded
                                : a.label == 'Home'
                                ? Icons.home_outlined
                                : Icons.place_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            a.label,
                            style: AppTheme.body(15, weight: FontWeight.w800),
                          ),
                          const SizedBox(width: 8),
                          if (a.isDefault)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Default',
                                style: TextStyle(
                                  color: AppColors.success,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          const Spacer(),
                          if (!selectMode)
                            PopupMenuButton<String>(
                              icon: const Icon(
                                Icons.more_horiz_rounded,
                                color: AppColors.muted,
                              ),
                              onSelected: (action) async {
                                if (action == 'edit') {
                                  _addOrEdit(context, addresses, a);
                                } else if (action == 'default') {
                                  _save(
                                    context,
                                    addresses
                                        .map(
                                          (x) => x.copyWith(
                                            isDefault: x.id == a.id,
                                          ),
                                        )
                                        .toList(),
                                    'Default address changed',
                                  );
                                } else if (action == 'delete') {
                                  final ok = await confirmDialog(
                                    context,
                                    title: 'Delete address?',
                                    message: 'This address will be removed.',
                                    confirmText: 'Delete',
                                    danger: true,
                                  );
                                  if (ok && context.mounted) {
                                    _save(
                                      context,
                                      addresses
                                          .where((x) => x.id != a.id)
                                          .toList(),
                                      'Address deleted',
                                    );
                                  }
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                if (!a.isDefault)
                                  const PopupMenuItem(
                                    value: 'default',
                                    child: Text('Set as default'),
                                  ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            )
                          else
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.muted,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${a.fullName} · ${a.phone}',
                        style: AppTheme.body(14, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        a.oneLine,
                        style: AppTheme.body(13.5, color: AppColors.muted),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _AddressForm extends StatefulWidget {
  final Address? existing;
  final String defaultName;
  final String defaultPhone;

  const _AddressForm({
    required this.existing,
    required this.defaultName,
    required this.defaultPhone,
  });

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.existing?.fullName ?? widget.defaultName,
  );
  late final _phone = TextEditingController(
    text: widget.existing?.phone ?? widget.defaultPhone,
  );
  late final _line = TextEditingController(text: widget.existing?.line ?? '');
  late final _city = TextEditingController(text: widget.existing?.city ?? '');
  late String _label = widget.existing?.label ?? 'Home';
  late bool _isDefault = widget.existing?.isDefault ?? false;

  static const _labels = ['Home', 'Office', 'Other'];

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _line.dispose();
    _city.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      Address(
        id:
            widget.existing?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        label: _label,
        fullName: _name.text.trim(),
        phone: _phone.text.trim(),
        line: _line.text.trim(),
        city: _city.text.trim(),
        isDefault: _isDefault,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              Text(
                widget.existing == null ? 'New address' : 'Edit address',
                style: AppTheme.heading(22),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final l in _labels)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(l),
                        selected: _label == l,
                        showCheckmark: false,
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.border),
                        labelStyle: TextStyle(
                          color: _label == l ? Colors.white : AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _label = l),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _name,
                label: 'Full name',
                textInputAction: TextInputAction.next,
                validator: (v) => validateRequired(v, 'a name'),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _phone,
                label: 'Phone',
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                validator: validatePhone,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _line,
                label: 'House / street / area',
                textInputAction: TextInputAction.next,
                validator: (v) => validateRequired(v, 'the address'),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _city,
                label: 'City',
                textInputAction: TextInputAction.done,
                validator: (v) => validateRequired(v, 'the city'),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Use as default address'),
                value: _isDefault,
                onChanged: (v) => setState(() => _isDefault = v),
              ),
              const SizedBox(height: 8),
              AppButton(label: 'Save address', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
