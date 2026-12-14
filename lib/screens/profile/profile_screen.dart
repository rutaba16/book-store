import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';
import '../admin/admin_dashboard_screen.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../main_shell.dart';
import '../orders/orders_screen.dart';
import 'addresses_screen.dart';
import 'edit_profile_screen.dart';
import 'help_screen.dart';
import 'payment_methods_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cartCount = context.select<CartProvider, int>((c) => c.count);
    final wishCount = context.select<WishlistProvider, int>((w) => w.count);
    final addrCount = auth.profile?.addresses.length ?? 0;

    return SafeArea(
      bottom: false,
      child: ResponsiveCenter(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text('Profile', style: AppTheme.heading(30)),
            const SizedBox(height: 16),
            if (auth.isLoggedIn) _UserCard(auth: auth) else const _GuestCard(),
            if (auth.isLoggedIn) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  _QuickStat(
                    icon: Icons.favorite_border_rounded,
                    label: 'Wishlist',
                    value: '$wishCount',
                    onTap: () => MainShell.currentTab.value = MainShell.wishlist,
                  ),
                  const SizedBox(width: 10),
                  _QuickStat(
                    icon: Icons.shopping_bag_outlined,
                    label: 'In cart',
                    value: '$cartCount',
                    onTap: () => MainShell.currentTab.value = MainShell.cart,
                  ),
                  const SizedBox(width: 10),
                  _QuickStat(
                    icon: Icons.location_on_outlined,
                    label: 'Addresses',
                    value: '$addrCount',
                    onTap: () => _open(context, const AddressesScreen()),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),
          if (auth.isLoggedIn) ...[
            if (auth.isAdmin) ...[
              _MenuTile(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Admin panel',
                subtitle: 'Manage books, orders and users',
                highlight: true,
                onTap: () => _open(context, const AdminDashboardScreen()),
              ),
              const SizedBox(height: 16),
            ],
            const _GroupLabel('Shopping'),
            _MenuTile(
              icon: Icons.receipt_long_outlined,
              title: 'My orders',
              subtitle: 'Track and view order history',
              onTap: () => _open(context, const OrdersScreen()),
            ),
            _MenuTile(
              icon: Icons.favorite_border_rounded,
              title: 'Wishlist',
              subtitle: 'Books saved for later',
              onTap: () => MainShell.currentTab.value = MainShell.wishlist,
            ),
            const SizedBox(height: 16),
            const _GroupLabel('Account'),
            _MenuTile(
              icon: Icons.person_outline_rounded,
              title: 'Edit profile',
              subtitle: 'Name, phone and password',
              onTap: () => _open(context, const EditProfileScreen()),
            ),
            _MenuTile(
              icon: Icons.location_on_outlined,
              title: 'Shipping addresses',
              subtitle: '${auth.profile?.addresses.length ?? 0} saved',
              onTap: () => _open(context, const AddressesScreen()),
            ),
            _MenuTile(
              icon: Icons.credit_card_rounded,
              title: 'Payment methods',
              subtitle:
                  '${(auth.profile?.paymentMethods.length ?? 0) + 1} available',
              onTap: () => _open(context, const PaymentMethodsScreen()),
            ),
            const SizedBox(height: 16),
          ],
          const _GroupLabel('Support'),
          _MenuTile(
            icon: Icons.help_outline_rounded,
            title: 'Help & FAQs',
            subtitle: 'How to use the app',
            onTap: () => _open(context, const HelpScreen()),
          ),
          if (auth.isLoggedIn) ...[
            const SizedBox(height: 16),
            _MenuTile(
              icon: Icons.logout_rounded,
              title: 'Log out',
              danger: true,
              onTap: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'Log out?',
                  message: 'You can log in again any time.',
                  confirmText: 'Log out',
                  danger: true,
                );
                if (!ok || !context.mounted) return;
                await context.read<AuthProvider>().signOut();
                MainShell.currentTab.value = MainShell.home;
              },
            ),
          ],
          const SizedBox(height: 24),
            Center(
              child: Text(
                'Paper & Ink · version 1.0.0',
                style: AppTheme.body(12, color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _QuickStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SoftCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        onTap: onTap,
        child: Column(
          children: [
            Icon(icon, size: 20, color: AppColors.accent),
            const SizedBox(height: 6),
            Text(value, style: AppTheme.heading(20)),
            Text(label, style: AppTheme.body(11.5, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final AuthProvider auth;
  const _UserCard({required this.auth});

  @override
  Widget build(BuildContext context) {
    final name = auth.displayName;
    final email = auth.profile?.email ?? auth.user?.email ?? '';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Text(
              initials(name),
              style: AppTheme.heading(24, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.heading(21, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    13.5,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
                if (auth.isAdmin) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'ADMIN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hello, reader!',
            style: AppTheme.heading(24, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Create an account to order books, keep a wishlist and write reviews.',
            style: AppTheme.body(
              14,
              color: Colors.white.withValues(alpha: 0.78),
            ).copyWith(height: 1.45),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  child: const Text('Log in'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
                  child: const Text('Sign up'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  final String text;
  const _GroupLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: AppTheme.body(
          11.5,
          weight: FontWeight.w800,
          color: AppColors.muted,
        ).copyWith(letterSpacing: 1),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;
  final bool highlight;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.danger = false,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? AppColors.danger
        : (highlight ? AppColors.accent : AppColors.primary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        color: highlight
            ? AppColors.accent.withValues(alpha: 0.06)
            : Colors.white,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.body(
                      15,
                      weight: FontWeight.w700,
                      color: danger ? AppColors.danger : AppColors.text,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppTheme.body(12.5, color: AppColors.muted),
                    ),
                ],
              ),
            ),
            if (!danger)
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
