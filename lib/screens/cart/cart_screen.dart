import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/db.dart';
import '../../services/order_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/book_cards.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/common.dart';
import '../main_shell.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  Future<void> _confirmClear(BuildContext context, CartProvider cart) async {
    final ok = await confirmDialog(
      context,
      title: 'Clear cart?',
      message: 'All books in your cart will be removed.',
      confirmText: 'Clear',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final error = await runSafely(cart.clear);
    if (!context.mounted) return;
    showMessage(context, error ?? 'Cart cleared', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cart = context.watch<CartProvider>();
    final books = context.watch<BookProvider>();

    Widget body;
    if (!auth.isLoggedIn) {
      body = EmptyState(
        icon: Icons.shopping_bag_outlined,
        title: 'Your cart is waiting',
        message: 'Log in to add books to your cart and place orders.',
        buttonText: 'Log in',
        onButton: () => requireLogin(context),
      );
    } else if (cart.isEmpty) {
      body = EmptyState(
        icon: Icons.shopping_bag_outlined,
        title: 'Your cart is empty',
        message: 'Find a book you love and tap "Add to cart".',
        buttonText: 'Browse books',
        onButton: () => MainShell.currentTab.value = MainShell.home,
      );
    } else {
      body = _CartList(cart: cart, books: books);
    }

    return SafeArea(
      bottom: false,
      child: ResponsiveCenter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text('My cart', style: AppTheme.heading(30)),
                  const SizedBox(width: 10),
                  if (cart.count > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${cart.count} ${cart.count == 1 ? 'item' : 'items'}',
                        style: AppTheme.body(14, color: AppColors.muted),
                      ),
                    ),
                  const Spacer(),
                  if (auth.isLoggedIn && !cart.isEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: () => _confirmClear(context, cart),
                      icon: const Icon(Icons.delete_sweep_outlined, size: 19),
                      label: const Text('Clear'),
                    ),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _CartList extends StatelessWidget {
  final CartProvider cart;
  final BookProvider books;

  const _CartList({required this.cart, required this.books});

  @override
  Widget build(BuildContext context) {
    final subtotal = cart.subtotal(books);
    final shipping = OrderService.shippingFor(subtotal);
    final hasStockIssue = cart.hasStockIssues(books);

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            itemCount: cart.items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final item = cart.items[i];
              final book = books.byId(item.bookId);

              // The book was deleted by the admin.
              if (book == null) {
                return SoftCard(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('This book is no longer available.'),
                      ),
                      TextButton(
                        onPressed: () => cart.remove(item.bookId),
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                );
              }

              return Dismissible(
                key: ValueKey('cart-${item.bookId}'),
                direction: DismissDirection.endToStart,
                onDismissed: (_) {
                  cart.remove(book.id);
                  showMessage(context, 'Removed "${book.title}"');
                },
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                  ),
                ),
                child: SoftCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () =>
                      openBook(context, book, heroTag: 'cart-${book.id}'),
                  child: Row(
                    children: [
                      Hero(
                        tag: 'cart-${book.id}',
                        child: BookCover(
                          imageUrl: book.coverUrl,
                          title: book.title,
                          width: 70,
                          height: 104,
                          radius: 10,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              book.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(15, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              book.author,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(13, color: AppColors.muted),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    formatPrice(book.price * item.qty),
                                    style: AppTheme.body(
                                      15,
                                      weight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                QtyStepper(
                                  qty: item.qty,
                                  max: book.stock < 1 ? 1 : book.stock,
                                  onChanged: (q) => cart.setQty(book.id, q),
                                ),
                              ],
                            ),
                            if (item.qty > book.stock)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  book.stock == 0
                                      ? 'Out of stock – please remove'
                                      : 'Only ${book.stock} left in stock',
                                  style: AppTheme.body(
                                    12,
                                    weight: FontWeight.w600,
                                    color: AppColors.danger,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        _SummaryCard(
          subtotal: subtotal,
          shipping: shipping,
          hasStockIssue: hasStockIssue,
          onCheckout: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const CheckoutScreen())),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double subtotal;
  final double shipping;
  final bool hasStockIssue;
  final VoidCallback onCheckout;

  const _SummaryCard({
    required this.subtotal,
    required this.shipping,
    required this.hasStockIssue,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    final left = OrderService.freeShippingAbove - subtotal;
    final progress = (subtotal / OrderService.freeShippingAbove).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  left > 0
                      ? 'Add ${formatPrice(left)} more for FREE delivery 🚚'
                      : 'You unlocked FREE delivery! 🎉',
                  style: AppTheme.body(
                    12.5,
                    weight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: Colors.white,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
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
          if (hasStockIssue)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Please adjust or remove out-of-stock items before checkout.',
                style: AppTheme.body(
                  12,
                  weight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
            ),
          const SizedBox(height: 14),
          AppButton(
            label: 'Proceed to checkout',
            icon: Icons.lock_outline_rounded,
            onPressed: subtotal > 0 && !hasStockIssue ? onCheckout : null,
          ),
        ],
      ),
    );
  }
}

/// "Subtotal ........ Rs. 2,400"
class PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const PriceRow({
    super.key,
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: bold
                  ? AppTheme.body(16, weight: FontWeight.w800)
                  : AppTheme.body(14, color: AppColors.muted),
            ),
          ),
          Text(
            value,
            style: bold
                ? AppTheme.heading(20, color: AppColors.primary)
                : AppTheme.body(14, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
