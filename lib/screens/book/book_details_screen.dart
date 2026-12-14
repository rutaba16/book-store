import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/book.dart';
import '../../models/review.dart';
import '../../providers/auth_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/db.dart';
import '../../services/review_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/book_cards.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/common.dart';
import '../../widgets/rating_stars.dart';
import '../main_shell.dart';
import 'book_list_screen.dart';
import 'write_review_sheet.dart';

class BookDetailsScreen extends StatefulWidget {
  final String bookId;
  final String heroTag;

  const BookDetailsScreen({
    super.key,
    required this.bookId,
    required this.heroTag,
  });

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  // The stream is created ONCE here (not in build), so rebuilding the
  // screen never opens a new connection to the server.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _reviewsStream =
      Db.reviews(widget.bookId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots();

  bool _showFullDescription = false;

  Future<void> _copyBookInfo(Book book) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            '${book.title} by ${book.author} (${book.genre}) · ${formatPrice(book.price)} on Paper & Ink',
      ),
    );
    if (!mounted) return;
    showMessage(context, 'Book info copied to clipboard');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookProvider>();
    final book = provider.byId(widget.bookId);

    if (book == null) {
      return Scaffold(
        appBar: AppBar(),
        body: provider.loading
            ? const Center(child: CircularProgressIndicator())
            : const EmptyState(
                icon: Icons.menu_book_rounded,
                title: 'Book not available',
                message: 'This book was removed from the store.',
              ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _coverAppBar(book),
          SliverToBoxAdapter(
            child: ResponsiveCenter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _details(book),
                  _reviews(book),
                  _related(provider.related(book)),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BuyBar(book: book),
    );
  }

  // ------------------------------- Top cover --------------------------------

  Widget _coverAppBar(Book book) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 380,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leading: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Center(
          child: CircleIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
      ),
      leadingWidth: 62,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Center(
            child: CircleIconButton(
              icon: Icons.share_outlined,
              onTap: () => _copyBookInfo(book),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: WishlistHeart(book: book, size: 42),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Blurred cover as a soft background
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: BookCover(
                imageUrl: book.coverUrl,
                title: book.title,
                radius: 0,
                shadow: false,
                webHtml: false,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background.withValues(alpha: 0.35),
                    AppColors.background,
                  ],
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, 0.45),
              child: Hero(
                tag: widget.heroTag,
                child: BookCover(
                  imageUrl: book.coverUrl,
                  title: book.title,
                  author: book.author,
                  width: 176,
                  height: 264,
                  radius: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------ Main details ------------------------------

  Widget _details(Book book) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(
                text: book.genre,
                color: AppColors.primary,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BookListScreen.genre(book.genre),
                  ),
                ),
              ),
              if (book.isBestseller)
                const _Pill(text: '★ Bestseller', color: AppColors.accent),
              if (!book.inStock)
                const _Pill(text: 'Out of stock', color: AppColors.danger)
              else if (book.stock <= 5)
                _Pill(text: 'Only ${book.stock} left', color: AppColors.gold)
              else
                const _Pill(text: 'In stock', color: AppColors.success),
            ],
          ),
          const SizedBox(height: 14),
          Text(book.title, style: AppTheme.heading(28)),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BookListScreen.author(book.author),
              ),
            ),
            child: Text.rich(
              TextSpan(
                text: 'by ',
                style: AppTheme.body(15, color: AppColors.muted),
                children: [
                  TextSpan(
                    text: book.author,
                    style: AppTheme.body(
                      15,
                      weight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              RatingStars(rating: book.rating, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  book.ratingCount == 0
                      ? 'No ratings yet'
                      : '${book.rating.toStringAsFixed(1)} · ${book.ratingCount} '
                            '${book.ratingCount == 1 ? 'review' : 'reviews'}'
                            '${book.soldCount > 0 ? ' · ${book.soldCount} sold' : ''}',
                  style: AppTheme.body(
                    13.5,
                    weight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _InfoBox(
                icon: Icons.menu_book_outlined,
                label: 'Pages',
                value: book.pages > 0 ? '${book.pages}' : '—',
              ),
              const SizedBox(width: 10),
              _InfoBox(
                icon: Icons.translate_rounded,
                label: 'Language',
                value: book.language,
              ),
              const SizedBox(width: 10),
              _InfoBox(
                icon: Icons.event_outlined,
                label: 'Released',
                value: '${book.releaseDate.year}',
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('About this book', style: AppTheme.heading(20)),
          const SizedBox(height: 10),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            alignment: Alignment.topCenter,
            child: Text(
              book.description.isEmpty
                  ? 'No description yet.'
                  : book.description,
              maxLines: _showFullDescription ? null : 4,
              overflow: _showFullDescription ? null : TextOverflow.ellipsis,
              style: AppTheme.body(
                15,
                color: const Color(0xFF4A4640),
              ).copyWith(height: 1.6),
            ),
          ),
          if (book.description.length > 180)
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () =>
                  setState(() => _showFullDescription = !_showFullDescription),
              child: Text(_showFullDescription ? 'Show less' : 'Read more'),
            ),
        ],
      ),
    );
  }

  // -------------------------------- Reviews ---------------------------------

  Widget _reviews(Book book) {
    final auth = context.watch<AuthProvider>();
    final myUid = auth.uid;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _reviewsStream,
      builder: (context, snap) {
        final reviews = snap.hasData
            ? snap.data!.docs.map(Review.fromDoc).toList()
            : <Review>[];
        Review? myReview;
        for (final r in reviews) {
          if (r.userId == myUid) myReview = r;
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ratings & reviews',
                      style: AppTheme.heading(20),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _writeReview(book, myReview),
                    icon: Icon(
                      myReview == null
                          ? Icons.rate_review_outlined
                          : Icons.edit_outlined,
                      size: 18,
                    ),
                    label: Text(
                      myReview == null ? 'Write a review' : 'Edit review',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _RatingSummary(book: book, reviews: reviews),
              const SizedBox(height: 16),
              if (snap.hasError)
                const Text(
                  'Could not load reviews right now.',
                  style: TextStyle(color: AppColors.muted),
                )
              else if (!snap.hasData)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                )
              else if (reviews.isEmpty)
                Text(
                  book.ratingCount > 0
                      ? 'Customer written reviews will appear here.'
                      : 'No reviews yet. Be the first to share what you think!',
                  style: AppTheme.body(14, color: AppColors.muted),
                )
              else
                for (final r in reviews)
                  _ReviewTile(
                    review: r,
                    bookId: book.id,
                    myUid: myUid,
                    canDelete: r.userId == myUid || auth.isAdmin,
                    onDelete: () => _deleteReview(book.id, r),
                  ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _writeReview(Book book, Review? existing) async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    final auth = context.read<AuthProvider>();

    final saved = await showWriteReviewSheet(
      context,
      onSubmit: (rating, comment) => ReviewService.submit(
        bookId: book.id,
        userId: auth.uid!,
        userName: auth.displayName,
        rating: rating,
        comment: comment,
      ),
      bookTitle: book.title,
      initialRating: existing?.rating ?? 0,
      initialComment: existing?.comment ?? '',
    );
    if (saved == true && mounted) {
      showMessage(context, 'Thanks! Your review is live.');
    }
  }

  Future<void> _deleteReview(String bookId, Review review) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete review?',
      message: 'This review will be permanently removed.',
      confirmText: 'Delete',
      danger: true,
    );
    if (!ok || !mounted) return;
    final error = await runSafely(
      () => ReviewService.deleteReview(bookId: bookId, userId: review.userId),
    );
    if (!mounted) return;
    showMessage(
      context,
      error ?? 'Review deleted',
      error: error != null,
    );
  }

  // ------------------------------- Related ----------------------------------

  Widget _related(List<Book> books) {
    if (books.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'You may also like'),
          BookHorizontalList(
            books: books,
            listName: 'related-${widget.bookId}',
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _BuyBar extends StatelessWidget {
  final Book book;
  const _BuyBar({required this.book});

  @override
  Widget build(BuildContext context) {
    final qtyInCart = context.select<CartProvider, int>(
      (c) => c.qtyOf(book.id),
    );

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Price',
                    style: AppTheme.body(12.5, color: AppColors.muted),
                  ),
                  Text(
                    formatPrice(book.price),
                    style: AppTheme.heading(22, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              if (qtyInCart > 0) ...[
                QtyStepper(
                  qty: qtyInCart,
                  max: book.stock < 1 ? 1 : book.stock,
                  onChanged: (q) =>
                      context.read<CartProvider>().setQty(book.id, q),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: !book.inStock
                    ? const AppButton(
                        label: 'Out of stock',
                        onPressed: null,
                      )
                    : qtyInCart > 0
                    ? AppButton(
                        label: 'View cart ($qtyInCart)',
                        icon: Icons.shopping_bag_rounded,
                        color: AppColors.success,
                        onPressed: () =>
                            MainShell.goToTab(context, MainShell.cart),
                      )
                    : AppButton(
                        label: 'Add to cart',
                        icon: Icons.add_shopping_cart_rounded,
                        onPressed: () async {
                          if (!await requireLogin(context)) return;
                          if (!context.mounted) return;
                          context.read<CartProvider>().add(book);
                          showMessage(
                            context,
                            '"${book.title}" added to cart',
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color color;
  final VoidCallback? onTap;

  const _Pill({required this.text, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoBox({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: AppColors.accent),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(14.5, weight: FontWeight.w800),
            ),
            Text(label, style: AppTheme.body(11.5, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

class _RatingSummary extends StatelessWidget {
  final Book book;
  final List<Review> reviews;

  const _RatingSummary({required this.book, required this.reviews});

  @override
  Widget build(BuildContext context) {
    final counts = List<int>.filled(5, 0);
    for (final r in reviews) {
      if (r.rating >= 1 && r.rating <= 5) {
        counts[r.rating - 1]++;
      }
    }
    final maxCount = counts.fold<int>(0, (a, b) => a > b ? a : b);

    return SoftCard(
      child: Row(
        children: [
          Column(
            children: [
              Text(
                book.ratingCount == 0 ? '–' : book.rating.toStringAsFixed(1),
                style: AppTheme.heading(40),
              ),
              RatingStars(rating: book.rating, size: 16),
              const SizedBox(height: 4),
              Text(
                '${book.ratingCount} ratings',
                style: AppTheme.body(12, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                for (var star = 5; star >= 1; star--)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2.5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          child: Text(
                            '$star',
                            style: AppTheme.body(12, weight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: maxCount == 0
                                  ? 0
                                  : counts[star - 1] / maxCount,
                              minHeight: 7,
                              backgroundColor: AppColors.soft,
                              color: AppColors.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final Review review;
  final String bookId;
  final String? myUid;
  final bool canDelete;
  final VoidCallback onDelete;

  const _ReviewTile({
    required this.review,
    required this.bookId,
    required this.myUid,
    required this.canDelete,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final liked = review.isLikedBy(myUid);
    final isMine = review.userId == myUid;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isMine
              ? AppColors.primary.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(
                text: initials(review.userName),
                seed: review.userName,
                size: 38,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMine ? '${review.userName} (you)' : review.userName,
                      style: AppTheme.body(14, weight: FontWeight.w700),
                    ),
                    Text(
                      timeAgo(review.createdAt),
                      style: AppTheme.body(12, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              RatingStars(rating: review.rating.toDouble(), size: 15),
              if (canDelete) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Delete review',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
          if (review.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              review.comment,
              style: AppTheme.body(
                14,
                color: const Color(0xFF4A4640),
              ).copyWith(height: 1.5),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                foregroundColor: liked ? AppColors.accent : AppColors.muted,
              ),
              onPressed: () async {
                if (!await requireLogin(context)) return;
                if (!context.mounted) return;
                final uid = context.read<AuthProvider>().uid;
                if (uid == null) return;
                if (review.userId == uid) {
                  showMessage(context, "You can't like your own review");
                  return;
                }
                ReviewService.toggleLike(
                  bookId: bookId,
                  reviewUserId: review.userId,
                  myUid: uid,
                  currentlyLiked: review.isLikedBy(uid),
                );
              },
              icon: Icon(
                liked
                    ? Icons.thumb_up_alt_rounded
                    : Icons.thumb_up_alt_outlined,
                size: 18,
              ),
              label: Text(
                review.likes.isEmpty
                    ? 'Helpful'
                    : 'Helpful · ${review.likes.length}',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
