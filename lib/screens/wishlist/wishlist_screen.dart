import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/book_cards.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/common.dart';
import '../../widgets/rating_stars.dart';
import '../main_shell.dart';

/// Books the user wants to buy later.
class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final wishlist = context.watch<WishlistProvider>();
    final books = context.watch<BookProvider>();
    final cart = context.watch<CartProvider>();

    // Only show books that still exist in the store.
    final saved = [
      for (final id in wishlist.ids)
        if (books.byId(id) != null) books.byId(id)!,
    ];

    final movable = saved
        .where((b) => b.inStock && !cart.contains(b.id))
        .toList();

    Widget body;
    if (!auth.isLoggedIn) {
      body = EmptyState(
        icon: Icons.favorite_border_rounded,
        title: 'Save books for later',
        message: 'Log in to build your wishlist of books to buy in the future.',
        buttonText: 'Log in',
        onButton: () => requireLogin(context),
      );
    } else if (saved.isEmpty) {
      body = EmptyState(
        icon: Icons.favorite_border_rounded,
        title: 'Your wishlist is empty',
        message: 'Tap the ♥ on any book to save it here.',
        buttonText: 'Discover books',
        onButton: () => MainShell.currentTab.value = MainShell.explore,
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: saved.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final book = saved[i];
          final inCart = cart.contains(book.id);
          return SoftCard(
            padding: const EdgeInsets.all(12),
            onTap: () => openBook(context, book, heroTag: 'wish-${book.id}'),
            child: Row(
              children: [
                Hero(
                  tag: 'wish-${book.id}',
                  child: BookCover(
                    imageUrl: book.coverUrl,
                    title: book.title,
                    width: 76,
                    height: 112,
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
                      const SizedBox(height: 6),
                      RatingStars(rating: book.rating, size: 14),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatPrice(book.price),
                              style: AppTheme.body(
                                15,
                                weight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          _SmallButton(
                            icon: inCart
                                ? Icons.check_rounded
                                : Icons.add_shopping_cart_rounded,
                            color: inCart
                                ? AppColors.success
                                : AppColors.primary,
                            onTap: !book.inStock || inCart
                                ? null
                                : () {
                                    cart.add(book);
                                    showMessage(context, 'Moved to your cart');
                                  },
                          ),
                          const SizedBox(width: 8),
                          _SmallButton(
                            icon: Icons.delete_outline_rounded,
                            color: AppColors.danger,
                            onTap: () {
                              wishlist.remove(book.id);
                              showMessage(context, 'Removed from wishlist');
                            },
                          ),
                        ],
                      ),
                      if (!book.inStock)
                        Text(
                          'Out of stock',
                          style: AppTheme.body(
                            12,
                            weight: FontWeight.w700,
                            color: AppColors.danger,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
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
                  Text('Wishlist', style: AppTheme.heading(30)),
                  const SizedBox(width: 10),
                  if (saved.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${saved.length} saved',
                        style: AppTheme.body(14, color: AppColors.muted),
                      ),
                    ),
                  const Spacer(),
                  if (movable.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        cart.addAll(movable);
                        showMessage(
                          context,
                          'Added ${movable.length} book${movable.length == 1 ? '' : 's'} to cart',
                        );
                      },
                      icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                      label: const Text('Add all'),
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

class _SmallButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _SmallButton({required this.icon, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }
}
