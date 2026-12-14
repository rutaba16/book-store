import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/book_order.dart';
import '../../providers/book_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/db.dart';
import '../../services/order_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/common.dart';
import '../cart/cart_screen.dart';
import '../main_shell.dart';

/// Order details with a live tracking timeline.
/// The same screen is used by the admin ([adminMode]) to update the status.
class OrderDetailsScreen extends StatefulWidget {
  final String orderId;
  final bool adminMode;

  const OrderDetailsScreen({
    super.key,
    required this.orderId,
    this.adminMode = false,
  });

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _stream = Db.orders
      .doc(widget.orderId)
      .snapshots();

  bool _busy = false;

  void _reloadStream() {
    setState(() {
      _stream = Db.orders.doc(widget.orderId).snapshots();
    });
  }

  Future<void> _cancel(BookOrder order) async {
    final ok = await confirmDialog(
      context,
      title: 'Cancel this order?',
      message:
          'Order ${order.shortId} will be cancelled. This cannot be undone.',
      confirmText: 'Cancel order',
      danger: true,
    );
    if (!ok || !mounted) return;
    await _changeStatus(OrderStatus.cancelled, 'Cancelled by customer.');
  }

  Future<void> _changeStatus(String status, String note) async {
    setState(() => _busy = true);
    final error = await runSafely(
      () => OrderService.updateStatus(
        orderId: widget.orderId,
        status: status,
        note: note,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showMessage(
      context,
      error ?? 'Order updated to "$status"',
      error: error != null,
    );
  }

  void _reorder(BookOrder order) {
    final booksProvider = context.read<BookProvider>();
    final cartProvider = context.read<CartProvider>();
    var added = 0;
    for (final item in order.items) {
      final book = booksProvider.byId(item.bookId);
      if (book != null && book.inStock) {
        cartProvider.add(book, qty: item.qty.clamp(1, book.stock));
        added++;
      }
    }
    if (added == 0) {
      showMessage(
        context,
        'None of the books from this order are currently in stock.',
        error: true,
      );
      return;
    }
    showMessage(context, 'Added $added book${added == 1 ? '' : 's'} to your cart');
    MainShell.goToTab(context, MainShell.cart);
  }

  Future<void> _openStatusSheet(BookOrder order) async {
    final result = await showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _StatusSheet(current: order.status),
    );
    if (result == null || !mounted) return;
    final (status, note) = result;
    if (status == order.status && note.isEmpty) return;
    await _changeStatus(status, note);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order details')),
      body: ResponsiveCenter(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return EmptyState(
                icon: isPermissionError(snap.error)
                    ? Icons.lock_outline_rounded
                    : Icons.wifi_off_rounded,
                title: 'Could not load order',
                message: streamErrorMessage(
                  snap.error,
                  admin: widget.adminMode,
                ),
                buttonText: 'Try again',
                onButton: _reloadStream,
              );
            }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.data!.exists) {
            return const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Order not found',
              message: 'This order does not exist any more.',
            );
          }

          final order = BookOrder.fromDoc(snap.data!);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _header(order),
              const SizedBox(height: 16),
              _tracking(order),
              const SizedBox(height: 16),
              _items(order),
              const SizedBox(height: 16),
              _deliveryInfo(order),
              const SizedBox(height: 20),
              if (widget.adminMode)
                AppButton(
                  label: 'Update status',
                  icon: Icons.edit_note_rounded,
                  loading: _busy,
                  onPressed: () => _openStatusSheet(order),
                )
              else if (order.status == OrderStatus.placed)
                AppButton(
                  label: 'Cancel order',
                  outlined: true,
                  loading: _busy,
                  onPressed: () => _cancel(order),
                )
              else if (order.status == OrderStatus.delivered ||
                  order.status == OrderStatus.cancelled)
                AppButton(
                  label: 'Reorder books',
                  icon: Icons.replay_rounded,
                  onPressed: () => _reorder(order),
                ),
            ],
          );
        },
      ),
      ),
    );
  }

  Widget _header(BookOrder order) {
    final color = StatusChip.colorFor(order.status);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [color, Color.lerp(color, Colors.black, 0.3)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order ${order.shortId}',
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  order.status,
                  style: AppTheme.heading(26, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  'Placed on ${formatDateTime(order.createdAt)}',
                  style: AppTheme.body(
                    12.5,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            order.status == OrderStatus.delivered
                ? Icons.inventory_2_rounded
                : order.status == OrderStatus.cancelled
                ? Icons.cancel_rounded
                : Icons.local_shipping_rounded,
            color: Colors.white,
            size: 46,
          ),
        ],
      ),
    );
  }

  /// Vertical timeline: Placed → Confirmed → Shipped → Out for delivery → Delivered
  Widget _tracking(BookOrder order) {
    if (order.status == OrderStatus.cancelled) {
      final h = order.historyFor(OrderStatus.cancelled);
      return SoftCard(
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: AppColors.danger),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'This order was cancelled${h == null ? '' : ' on ${formatDateTime(h.time)}'}.'
                '${h != null && h.note.isNotEmpty ? '\n${h.note}' : ''}',
                style: AppTheme.body(14).copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      );
    }

    final currentIndex = OrderStatus.steps.indexOf(order.status);

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tracking', style: AppTheme.heading(18)),
          const SizedBox(height: 14),
          for (var i = 0; i < OrderStatus.steps.length; i++)
            _TimelineStep(
              title: OrderStatus.steps[i],
              update: order.historyFor(OrderStatus.steps[i]),
              done: i <= currentIndex,
              current: i == currentIndex,
              isLast: i == OrderStatus.steps.length - 1,
            ),
        ],
      ),
    );
  }

  Widget _items(BookOrder order) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Items', style: AppTheme.heading(18)),
          const SizedBox(height: 8),
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  BookCover(
                    imageUrl: item.coverUrl,
                    title: item.title,
                    width: 46,
                    height: 68,
                    radius: 7,
                    shadow: false,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(14, weight: FontWeight.w700),
                        ),
                        Text(
                          '${item.author} · Qty ${item.qty}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(12.5, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatPrice(item.total),
                    style: AppTheme.body(14, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          const Divider(height: 24),
          PriceRow(label: 'Subtotal', value: formatPrice(order.subtotal)),
          PriceRow(
            label: 'Delivery',
            value: order.shipping == 0 ? 'Free' : formatPrice(order.shipping),
          ),
          const Divider(height: 22),
          PriceRow(label: 'Total', value: formatPrice(order.total), bold: true),
        ],
      ),
    );
  }

  Widget _deliveryInfo(BookOrder order) {
    final a = order.address;
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Delivery & payment', style: AppTheme.heading(18)),
          const SizedBox(height: 12),
          if (widget.adminMode)
            _InfoLine(
              icon: Icons.person_outline_rounded,
              text: order.userName.isEmpty
                  ? (order.userEmail.isEmpty ? 'Customer' : order.userEmail)
                  : (order.userEmail.isEmpty
                      ? order.userName
                      : '${order.userName}\n${order.userEmail}'),
            ),
          _InfoLine(
            icon: Icons.location_on_outlined,
            text: '${a.fullName} · ${a.phone}\n${a.oneLine}',
          ),
          _InfoLine(icon: Icons.payments_outlined, text: order.paymentMethod),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: AppTheme.body(14).copyWith(height: 1.45)),
          ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final StatusUpdate? update;
  final bool done;
  final bool current;
  final bool isLast;

  const _TimelineStep({
    required this.title,
    required this.update,
    required this.done,
    required this.current,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final color = done ? AppColors.success : AppColors.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: current ? 24 : 20,
                  height: current ? 24 : 20,
                  decoration: BoxDecoration(
                    color: done ? AppColors.success : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2),
                    boxShadow: current
                        ? [
                            BoxShadow(
                              color: AppColors.success.withValues(alpha: 0.35),
                              blurRadius: 10,
                            ),
                          ]
                        : null,
                  ),
                  child: done
                      ? const Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: Colors.white,
                        )
                      : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: color,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.body(
                      14.5,
                      weight: current ? FontWeight.w800 : FontWeight.w600,
                      color: done ? AppColors.text : AppColors.muted,
                    ),
                  ),
                  if (update != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      formatDateTime(update!.time),
                      style: AppTheme.body(12, color: AppColors.muted),
                    ),
                    if (update!.note.isNotEmpty)
                      Text(
                        update!.note,
                        style: AppTheme.body(12.5, color: AppColors.muted),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet where the admin picks a new status and writes a note.
/// Returns (status, note).
class _StatusSheet extends StatefulWidget {
  final String current;
  const _StatusSheet({required this.current});

  @override
  State<_StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState extends State<_StatusSheet> {
  late String _selected = widget.current;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Update status', style: AppTheme.heading(22)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in OrderStatus.all)
                  ChoiceChip(
                    label: Text(s),
                    selected: _selected == s,
                    showCheckmark: false,
                    selectedColor: StatusChip.colorFor(s),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
                    labelStyle: TextStyle(
                      color: _selected == s ? Colors.white : AppColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _selected = s),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _note,
              label: 'Note for the customer (optional)',
              hint: 'e.g. Handed to TCS, tracking no. 12345',
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Save',
              onPressed: () =>
                  Navigator.pop(context, (_selected, _note.text.trim())),
            ),
          ],
        ),
      ),
    );
  }
}
