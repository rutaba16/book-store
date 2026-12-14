import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import '../screens/book/book_details_screen.dart';
import '../theme/app_theme.dart';
import '../utils/helpers.dart';
import 'book_cover.dart';
import 'common.dart';

/// Opens the details page of a book.
/// [heroTag] must be unique on the screen (the same book can show in two
/// lists), so we always add the list name to it.
void openBook(BuildContext context, Book book, {required String heroTag}) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => BookDetailsScreen(bookId: book.id, heroTag: heroTag),
    ),
  );
}

/// Heart button that adds / removes the book from the wishlist.
class WishlistHeart extends StatelessWidget {
  final Book book;
  final double size;

  const WishlistHeart({super.key, required this.book, this.size = 34});

  @override
  Widget build(BuildContext context) {
    final saved = context.select<WishlistProvider, bool>(
      (w) => w.contains(book.id),
    );

    return GestureDetector(
      onTap: () async {
        if (!await requireLogin(context)) return;
        if (!context.mounted) return;
        final added = context.read<WishlistProvider>().toggle(book.id);
        showMessage(
          context,
          added ? 'Added to your wishlist' : 'Removed from your wishlist',
        );
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.09),
              blurRadius: 8,
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: child),
          child: Icon(
            saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            key: ValueKey(saved),
            color: saved ? AppColors.accent : AppColors.text,
            size: size * 0.55,
          ),
        ),
      ),
    );
  }
}

/// Framed editorial card used in grids (Explore, All books, lists).
class BookGridCard extends StatelessWidget {
  final Book book;
  final String listName;

  const BookGridCard({super.key, required this.book, required this.listName});

  @override
  Widget build(BuildContext context) {
    final heroTag = '$listName-${book.id}';
    final inCart = context.select<CartProvider, bool>(
      (c) => c.contains(book.id),
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openBook(context, book, heroTag: heroTag),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Hero(
                        tag: heroTag,
                        child: BookCover(
                          imageUrl: book.coverUrl,
                          title: book.title,
                          author: book.author,
                          radius: 12,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: WishlistHeart(book: book, size: 32),
                    ),
                    if (!book.inStock)
                      const Positioned(
                        left: 6,
                        bottom: 6,
                        child: _Tag(text: 'Sold out', color: AppColors.danger),
                      )
                    else if (book.isBestseller)
                      const Positioned(
                        left: 6,
                        bottom: 6,
                        child: _Tag(text: 'Bestseller', color: AppColors.accent),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(14, weight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                book.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(12, color: AppColors.muted),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatPrice(book.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        if (book.ratingCount > 0)
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 13.5,
                                color: AppColors.gold,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                book.rating.toStringAsFixed(1),
                                style: AppTheme.body(
                                  11.5,
                                  weight: FontWeight.w700,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (book.inStock)
                    Material(
                      color: inCart
                          ? AppColors.success.withValues(alpha: 0.14)
                          : AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () async {
                          if (!await requireLogin(context)) return;
                          if (!context.mounted) return;
                          context.read<CartProvider>().add(book);
                          showMessage(
                            context,
                            '"${book.title}" added to cart',
                          );
                        },
                        child: SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(
                            inCart
                                ? Icons.check_rounded
                                : Icons.add_shopping_cart_rounded,
                            size: 17,
                            color: inCart ? AppColors.success : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  const _Tag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Horizontal scrolling row of books (Bestsellers, New arrivals ...).
class BookHorizontalList extends StatelessWidget {
  final List<Book> books;
  final String listName;

  const BookHorizontalList({
    super.key,
    required this.books,
    required this.listName,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 326,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: books.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) => SizedBox(
          width: 168,
          child: BookGridCard(book: books[i], listName: listName),
        ),
      ),
    );
  }
}

/// Grid settings shared by all book grids, so cards always fit nicely.
const bookGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 215,
  mainAxisSpacing: 16,
  crossAxisSpacing: 14,
  childAspectRatio: 0.51,
);

/// Placeholder grid while books are loading.
class BookGridSkeleton extends StatelessWidget {
  const BookGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      gridDelegate: bookGridDelegate,
      itemCount: 4,
      itemBuilder: (_, _) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: SkeletonBox(width: double.infinity)),
          SizedBox(height: 10),
          SkeletonBox(width: 110, height: 14, radius: 6),
          SizedBox(height: 6),
          SkeletonBox(width: 70, height: 12, radius: 6),
        ],
      ),
    );
  }
}
