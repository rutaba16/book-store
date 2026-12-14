import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/book_order.dart';
import '../../providers/auth_provider.dart';
import '../../services/db.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../main_shell.dart';
import 'order_card.dart';
import 'order_details_screen.dart';

/// Order history of the logged-in user, updated live.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;
  String _filter = 'All';

  static const _filters = ['All', 'Active', 'Delivered', 'Cancelled'];

  @override
  void initState() {
    super.initState();
    _initStream();
  }

  void _initStream() {
    final uid = context.read<AuthProvider>().uid;
    if (uid != null) {
      // Only a "where" filter – sorting happens on the phone, so no
      // special Firestore index is needed.
      _stream = Db.orders.where('userId', isEqualTo: uid).snapshots();
    }
  }

  void _reloadStream() {
    setState(_initStream);
  }

  bool _matches(BookOrder o) {
    switch (_filter) {
      case 'Active':
        return OrderStatus.isActive(o.status);
      case 'Delivered':
        return o.status == OrderStatus.delivered;
      case 'Cancelled':
        return o.status == OrderStatus.cancelled;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My orders'),
        actions: [
          if (_stream != null)
            IconButton(
              tooltip: 'Refresh orders',
              onPressed: _reloadStream,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: ResponsiveCenter(
        child: _stream == null
            ? const EmptyState(
                icon: Icons.lock_outline_rounded,
                title: 'Please log in',
                message: 'Log in to see your orders.',
              )
            : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return EmptyState(
                      icon: isPermissionError(snap.error)
                          ? Icons.lock_outline_rounded
                          : Icons.wifi_off_rounded,
                      title: 'Could not load orders',
                      message: streamErrorMessage(snap.error),
                      buttonText: 'Try again',
                      onButton: _reloadStream,
                    );
                  }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final all = snap.data!.docs.map(BookOrder.fromDoc).toList()
                  ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                if (all.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    message: 'When you buy books, your orders will show here.',
                    buttonText: 'Start shopping',
                    onButton: () => MainShell.goToTab(context, MainShell.home),
                  );
                }

                final shown = all.where(_matches).toList();

                return Column(
                  children: [
                    SizedBox(
                      height: 52,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        children: [
                          for (final f in _filters)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(f),
                                selected: _filter == f,
                                showCheckmark: false,
                                selectedColor: AppColors.primary,
                                backgroundColor: Colors.white,
                                side: const BorderSide(color: AppColors.border),
                                labelStyle: TextStyle(
                                  color: _filter == f
                                      ? Colors.white
                                      : AppColors.text,
                                  fontWeight: FontWeight.w600,
                                ),
                                onSelected: (_) => setState(() => _filter = f),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: shown.isEmpty
                          ? EmptyState(
                              icon: Icons.filter_alt_off_outlined,
                              title: 'Nothing here',
                              message:
                                  'No ${_filter.toLowerCase()} orders right now.',
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                              itemCount: shown.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, i) => OrderCard(
                                order: shown[i],
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => OrderDetailsScreen(
                                      orderId: shown[i].id,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                );
              },
            ),
      ),
    );
  }
}
