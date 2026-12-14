import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/book.dart';
import '../../models/book_order.dart';
import '../../providers/auth_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/db.dart';
import '../../services/order_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/common.dart';
import '../profile/addresses_screen.dart';
import '../profile/payment_methods_screen.dart';
import 'cart_screen.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  // Created once. Retrying uses the same id, so no duplicate orders.
  final String _orderId = Db.orders.doc().id;

  String? _addressId;
  String _paymentId = PaymentMethod.cashOnDelivery.id;
  bool _placing = false;

  Address? _selectedAddress(AppUser? user) {
    if (user == null || user.addresses.isEmpty) return null;
    for (final a in user.addresses) {
      if (a.id == _addressId) return a;
    }
    return user.defaultAddress;
  }

  List<PaymentMethod> _paymentOptions(AppUser? user) => [
    PaymentMethod.cashOnDelivery,
    ...?user?.paymentMethods,
  ];

  Future<void> _chooseAddress() async {
    final picked = await Navigator.of(context).push<Address>(
      MaterialPageRoute(
        builder: (_) => const AddressesScreen(selectMode: true),
      ),
    );
    if (picked != null && mounted) setState(() => _addressId = picked.id);
  }

  Future<void> _placeOrder() async {
    final auth = context.read<AuthProvider>();
    final cart = context.read<CartProvider>();
    final books = context.read<BookProvider>();
    final user = auth.profile;

    if (user == null) {
      showMessage(
        context,
        'Your profile is still loading. Try again.',
        error: true,
      );
      return;
    }
    final address = _selectedAddress(user);
    if (address == null) {
      showMessage(context, 'Please add a delivery address first.', error: true);
      return;
    }

    // Build the order items from the latest book data.
    final items = <OrderItem>[];
    for (final c in cart.items) {
      final book = books.byId(c.bookId);
      if (book == null) continue;
      if (c.qty > book.stock) {
        showMessage(
          context,
          book.stock == 0
              ? '"${book.title}" is out of stock. Please remove it from your cart.'
              : 'Only ${book.stock} copies of "${book.title}" are left.',
          error: true,
        );
        return;
      }
      items.add(
        OrderItem(
          bookId: book.id,
          title: book.title,
          author: book.author,
          coverUrl: book.coverUrl,
          price: book.price,
          qty: c.qty,
        ),
      );
    }
    if (items.isEmpty) {
      showMessage(context, 'Your cart is empty.', error: true);
      return;
    }

    final payment = _paymentOptions(user).firstWhere(
      (p) => p.id == _paymentId,
      orElse: () => PaymentMethod.cashOnDelivery,
    );

    setState(() => _placing = true);
    final error = await runSafely(
      () => OrderService.placeOrder(
        orderId: _orderId,
        user: user,
        items: items,
        address: address,
        paymentMethod: payment.title,
      ),
      timeout: const Duration(seconds: 25),
    );
    if (!mounted) return;
    setState(() => _placing = false);

    if (error != null) {
      showMessage(context, error, error: true);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OrderSuccessScreen(orderId: _orderId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().profile;
    final cart = context.watch<CartProvider>();
    final books = context.watch<BookProvider>();
    final address = _selectedAddress(user);
    final subtotal = cart.subtotal(books);
    final shipping = OrderService.shippingFor(subtotal);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ResponsiveCenter(
        child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _sectionTitle('Delivery address', Icons.location_on_outlined),
          if (address == null)
            SoftCard(
              onTap: _chooseAddress,
              child: Row(
                children: [
                  const Icon(
                    Icons.add_location_alt_outlined,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Add a delivery address',
                      style: AppTheme.body(15, weight: FontWeight.w700),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.muted,
                  ),
                ],
              ),
            )
          else
            SoftCard(
              onTap: _chooseAddress,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      address.label == 'Office'
                          ? Icons.work_outline_rounded
                          : Icons.home_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${address.label} · ${address.fullName}',
                          style: AppTheme.body(15, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          address.oneLine,
                          style: AppTheme.body(13.5, color: AppColors.muted),
                        ),
                        Text(
                          address.phone,
                          style: AppTheme.body(13.5, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Change',
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _sectionTitle('Payment method', Icons.payments_outlined),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PaymentMethodsScreen(),
                  ),
                ),
                child: const Text('Manage'),
              ),
            ],
          ),
          for (final p in _paymentOptions(user))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SelectableCard(
                selected: p.id == _paymentId,
                onTap: () => setState(() => _paymentId = p.id),
                child: Row(
                  children: [
                    Icon(_paymentIcon(p.type), color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.title,
                            style: AppTheme.body(14.5, weight: FontWeight.w700),
                          ),
                          Text(
                            p.subtitle,
                            style: AppTheme.body(12.5, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          _sectionTitle('Order summary', Icons.receipt_long_outlined),
          SoftCard(
            child: Column(
              children: [
                for (final c in cart.items)
                  if (books.byId(c.bookId) != null)
                    _summaryRow(books.byId(c.bookId)!, c.qty),
                const Divider(height: 24),
                PriceRow(label: 'Subtotal', value: formatPrice(subtotal)),
                PriceRow(
                  label: 'Delivery',
                  value: shipping == 0 ? 'Free' : formatPrice(shipping),
                ),
                const Divider(height: 22),
                PriceRow(
                  label: 'Total',
                  value: formatPrice(subtotal + shipping),
                  bold: true,
                ),
              ],
            ),
          ),
        ],
      ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: AppButton(
            label: 'Place order · ${formatPrice(subtotal + shipping)}',
            loading: _placing,
            onPressed: cart.isEmpty ? null : _placeOrder,
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(Book book, int qty) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          BookCover(
            imageUrl: book.coverUrl,
            title: book.title,
            width: 42,
            height: 62,
            radius: 6,
            shadow: false,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(14, weight: FontWeight.w700),
                ),
                Text(
                  'Qty $qty × ${formatPrice(book.price)}',
                  style: AppTheme.body(12.5, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Text(
            formatPrice(book.price * qty),
            style: AppTheme.body(14, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.accent),
          const SizedBox(width: 8),
          Text(text, style: AppTheme.heading(18)),
        ],
      ),
    );
  }
}

IconData _paymentIcon(String type) {
  switch (type) {
    case 'Card':
      return Icons.credit_card_rounded;
    case 'JazzCash':
    case 'EasyPaisa':
      return Icons.account_balance_wallet_outlined;
    default:
      return Icons.payments_outlined;
  }
}
