import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/book_order.dart';
import '../../services/db.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../orders/order_card.dart';
import '../orders/order_details_screen.dart';

class AdminOrdersScreen extends StatefulWidget {
  final String initialFilter;
  const AdminOrdersScreen({super.key, this.initialFilter = 'All'});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  // Fetch all orders without Firestore orderBy so documents with missing or
  // pending server timestamps are never omitted; sort newest-first in Dart.
  late Stream<QuerySnapshot<Map<String, dynamic>>> _stream = Db.orders
      .snapshots();

  late String _filter = widget.initialFilter;
  String _query = '';

  void _reloadStream() {
    setState(() => _stream = Db.orders.snapshots());
  }

  bool _matchesSearch(BookOrder o) {
    if (_query.isEmpty) return true;
    final q = _query;
    return o.id.toLowerCase().contains(q) ||
        o.shortId.toLowerCase().contains(q) ||
        o.userName.toLowerCase().contains(q) ||
        o.userEmail.toLowerCase().contains(q) ||
        o.items.any((item) => item.title.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final filters = ['All', ...OrderStatus.all];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage orders'),
        actions: [
          IconButton(
            tooltip: 'Refresh orders',
            onPressed: _reloadStream,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return EmptyState(
                icon: isPermissionError(snap.error)
                    ? Icons.lock_outline_rounded
                    : Icons.wifi_off_rounded,
                title: 'Could not load orders',
                message: streamErrorMessage(snap.error, admin: true),
                buttonText: 'Try again',
                onButton: _reloadStream,
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final all = snap.data!.docs.map(BookOrder.fromDoc).toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            final shown = all
                .where((o) => (_filter == 'All' || o.status == _filter) && _matchesSearch(o))
                .toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                  child: TextField(
                    onChanged: (v) =>
                        setState(() => _query = v.trim().toLowerCase()),
                    decoration: const InputDecoration(
                      hintText: 'Search by order ID, customer or book title',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                    children: [
                      for (final f in filters)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              f == 'All'
                                  ? 'All (${all.length})'
                                  : '$f (${all.where((o) => o.status == f).length})',
                            ),
                            selected: _filter == f,
                            showCheckmark: false,
                            selectedColor: AppColors.primary,
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.border),
                            labelStyle: TextStyle(
                              color:
                                  _filter == f ? Colors.white : AppColors.text,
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
                          icon: Icons.receipt_long_outlined,
                          title: all.isEmpty
                              ? 'No orders yet'
                              : 'No matching orders',
                          message: all.isEmpty
                              ? 'Customer orders will appear here as soon as they are placed.'
                              : 'Try changing the status filter or search query.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          itemCount: shown.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, i) => OrderCard(
                            order: shown[i],
                            showCustomer: true,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => OrderDetailsScreen(
                                  orderId: shown[i].id,
                                  adminMode: true,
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
