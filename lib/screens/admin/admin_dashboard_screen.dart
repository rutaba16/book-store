import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/sample_books.dart';
import '../../models/book_order.dart';
import '../../providers/auth_provider.dart';
import '../../providers/book_provider.dart';
import '../../services/admin_service.dart';
import '../../services/db.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';
import '../orders/order_card.dart';
import '../orders/order_details_screen.dart';
import 'admin_books_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_users_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // Created once so rebuilding doesn't reconnect unless retried.
  late Stream<QuerySnapshot<Map<String, dynamic>>> _orders = Db.orders
      .snapshots();
  late Stream<QuerySnapshot<Map<String, dynamic>>> _users = Db.users
      .snapshots();

  bool _seeding = false;

  void _reloadStreams() {
    setState(() {
      _orders = Db.orders.snapshots();
      _users = Db.users.snapshots();
    });
  }

  Future<void> _loadSamples() async {
    final ok = await confirmDialog(
      context,
      title: 'Load sample books?',
      message:
          'This adds ${sampleBooks.length} curated books to the store. Running it again will not create duplicates.',
      confirmText: 'Load books',
    );
    if (!ok || !mounted) return;
    setState(() => _seeding = true);
    final error = await runSafely(
      AdminService.loadSampleBooks,
      timeout: const Duration(seconds: 40),
    );
    if (!mounted) return;
    setState(() => _seeding = false);
    showMessage(
      context,
      error ?? '${sampleBooks.length} sample books added 📚',
      error: error != null,
    );
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    // Safety: only admins can see this screen.
    if (!context.watch<AuthProvider>().isAdmin) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Admins only',
          message: 'You need admin rights to open this page.',
        ),
      );
    }

    final bookProvider = context.watch<BookProvider>();
    final books = bookProvider.books;
    final lowStock = books.where((b) => b.stock <= 5).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin panel'),
        actions: [
          IconButton(
            tooltip: 'Refresh dashboard',
            onPressed: _reloadStreams,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _orders,
          builder: (context, orderSnap) {
            final orders = orderSnap.hasData
                ? (orderSnap.data!.docs.map(BookOrder.fromDoc).toList()
                    ..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
                : <BookOrder>[];
            final revenue = orders
                .where((o) => o.status != OrderStatus.cancelled)
                .fold<double>(0, (total, o) => total + o.total);
            final pending = orders
                .where((o) => o.status == OrderStatus.placed)
                .length;
            final recentOrders = orders.take(5).toList();

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _users,
              builder: (context, userSnap) {
                final streamError = orderSnap.hasError
                    ? orderSnap.error
                    : (userSnap.hasError ? userSnap.error : null);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    if (streamError != null) ...[
                      _ErrorCard(
                        message: streamErrorMessage(streamError, admin: true),
                        permission: isPermissionError(streamError),
                        onRetry: _reloadStreams,
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      'Overview',
                      style: AppTheme.body(14, color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 680;
                        final laptop = constraints.maxWidth >= 1000;
                        return GridView.count(
                          crossAxisCount: wide ? 4 : 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: laptop
                              ? 2.0
                              : (wide ? 1.4 : 1.45),
                          children: [
                            _StatCard(
                              icon: Icons.menu_book_rounded,
                              label: 'Books',
                              value: '${books.length}',
                              color: AppColors.primary,
                              onTap: () => _open(const AdminBooksScreen()),
                            ),
                            _StatCard(
                              icon: Icons.receipt_long_rounded,
                              label: 'Orders',
                              value: orderSnap.hasError
                                  ? 'Error'
                                  : orderSnap.hasData
                                  ? '${orders.length}'
                                  : '…',
                              color: orderSnap.hasError
                                  ? AppColors.danger
                                  : AppColors.accent,
                              onTap: () => _open(const AdminOrdersScreen()),
                            ),
                            _StatCard(
                              icon: Icons.people_alt_rounded,
                              label: 'Users',
                              value: userSnap.hasError
                                  ? 'Error'
                                  : userSnap.hasData
                                  ? '${userSnap.data!.docs.length}'
                                  : '…',
                              color: userSnap.hasError
                                  ? AppColors.danger
                                  : const Color(0xFF8E5572),
                              onTap: () => _open(const AdminUsersScreen()),
                            ),
                            _StatCard(
                              icon: Icons.payments_rounded,
                              label: 'Revenue',
                              value: orderSnap.hasError
                                  ? '—'
                                  : formatPrice(revenue),
                              color: AppColors.success,
                              onTap: () => _open(const AdminOrdersScreen()),
                            ),
                          ],
                        );
                      },
                    ),
                    if (pending > 0 ||
                        lowStock > 0 ||
                        !bookProvider.hasSeededCatalog) ...[
                      const SizedBox(height: 16),
                      SoftCard(
                        color: AppColors.gold.withValues(alpha: 0.08),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (pending > 0)
                              _Alert(
                                icon: Icons.notifications_active_outlined,
                                text:
                                    '$pending new ${pending == 1 ? 'order needs' : 'orders need'} confirming',
                                onTap: () => _open(
                                  const AdminOrdersScreen(
                                    initialFilter: OrderStatus.placed,
                                  ),
                                ),
                              ),
                            if (lowStock > 0)
                              _Alert(
                                icon: Icons.inventory_2_outlined,
                                text:
                                    '$lowStock ${lowStock == 1 ? 'book is' : 'books are'} low on stock (5 or less)',
                                onTap: () => _open(
                                  const AdminBooksScreen(
                                    initialFilter: BookAdminFilter.lowStock,
                                  ),
                                ),
                              ),
                            if (!bookProvider.hasSeededCatalog)
                              _Alert(
                                icon: Icons.cloud_upload_outlined,
                                text:
                                    'Sample books are not synced to Firestore yet — tap to load',
                                onTap: _seeding ? null : _loadSamples,
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (recentOrders.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Recent orders',
                              style: AppTheme.body(14, color: AppColors.muted),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _open(const AdminOrdersScreen()),
                            child: const Text('See all'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final order in recentOrders)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: OrderCard(
                            order: order,
                            showCustomer: true,
                            onTap: () => _open(
                              OrderDetailsScreen(
                                orderId: order.id,
                                adminMode: true,
                              ),
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Manage',
                      style: AppTheme.body(14, color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    _AdminTile(
                      icon: Icons.library_books_outlined,
                      title: 'Books',
                      subtitle: '${books.length} books · Add, edit or remove',
                      onTap: () => _open(const AdminBooksScreen()),
                    ),
                    _AdminTile(
                      icon: Icons.local_shipping_outlined,
                      title: 'Orders',
                      subtitle: orderSnap.hasData
                          ? '${orders.length} ${orders.length == 1 ? 'order' : 'orders'} · Update status and tracking'
                          : 'Update order status and tracking',
                      onTap: () => _open(const AdminOrdersScreen()),
                    ),
                    _AdminTile(
                      icon: Icons.manage_accounts_outlined,
                      title: 'Users',
                      subtitle: userSnap.hasData
                          ? '${userSnap.data!.docs.length} users · Roles and blocked accounts'
                          : 'Roles and blocked accounts',
                      onTap: () => _open(const AdminUsersScreen()),
                    ),
                    const SizedBox(height: 20),
                    AppButton(
                      label: 'Load sample books',
                      icon: Icons.auto_awesome_rounded,
                      outlined: true,
                      loading: _seeding,
                      onPressed: _loadSamples,
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final bool permission;
  final VoidCallback onRetry;

  const _ErrorCard({
    required this.message,
    required this.permission,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: AppColors.danger.withValues(alpha: 0.06),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                permission
                    ? Icons.lock_outline_rounded
                    : Icons.wifi_off_rounded,
                color: AppColors.danger,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  permission ? 'Permission error' : 'Could not load live data',
                  style: AppTheme.body(
                    14.5,
                    weight: FontWeight.w700,
                    color: AppColors.danger,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: AppTheme.body(13, color: AppColors.text).copyWith(
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppTheme.heading(24)),
          ),
          Text(label, style: AppTheme.body(12.5, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _Alert extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  const _Alert({required this.icon, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFFB7791F)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: AppTheme.body(13.5, weight: FontWeight.w600),
              ),
            ),
            if (onTap != null)
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.muted,
              ),
          ],
        ),
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.body(16, weight: FontWeight.w700),
                  ),
                  Text(
                    subtitle,
                    style: AppTheme.body(12.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
