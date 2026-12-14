import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/sample_books.dart';
import '../../models/book.dart';
import '../../providers/auth_provider.dart';
import '../../providers/book_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/admin_service.dart';
import '../../services/db.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/book_cards.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/common.dart';
import '../book/authors_screen.dart';
import '../book/book_list_screen.dart';
import '../main_shell.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _seeding = false;

  Future<void> _seedCatalog() async {
    setState(() => _seeding = true);
    final error = await runSafely(
      AdminService.loadSampleBooks,
      timeout: const Duration(seconds: 40),
    );
    if (!mounted) return;
    setState(() => _seeding = false);
    showMessage(
      context,
      error ?? '${sampleBooks.length} books added to the store!',
      error: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final books = context.watch<BookProvider>();
    final auth = context.watch<AuthProvider>();
    final popular = books.popular; // sorted once per build
    final genreCounts = books.genreCounts;

    return SafeArea(
      bottom: false,
      child: ResponsiveCenter(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: books.refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(child: _Header()),
              const SliverToBoxAdapter(child: _SearchBox()),
              if (books.loading)
                const SliverToBoxAdapter(child: _HomeSkeleton())
              else if (books.error != null && books.books.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Could not load books',
                    message: books.error!,
                    buttonText: 'Try again',
                    onButton: books.refresh,
                  ),
                )
              else ...[
                if (auth.isAdmin && !books.hasSeededCatalog)
                  SliverToBoxAdapter(
                    child: _AdminSeedBanner(
                      seeding: _seeding,
                      onSeed: _seedCatalog,
                    ),
                  ),
                SliverToBoxAdapter(
                  child: _FeaturedCarousel(
                    books: books.bestsellers.take(5).toList(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _GenreChips(
                    genres: books.genres,
                    counts: genreCounts,
                  ),
                ),
                const SliverToBoxAdapter(child: _PromoStrip()),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Bestsellers',
                    onSeeAll: () =>
                        _openList(context, BookListScreen.bestsellers()),
                  ),
                ),
                SliverToBoxAdapter(
                  child: BookHorizontalList(
                    books: books.bestsellers,
                    listName: 'best',
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Top rated',
                    onSeeAll: () =>
                        _openList(context, BookListScreen.topRated()),
                  ),
                ),
                SliverToBoxAdapter(
                  child: BookHorizontalList(
                    books: books.topRated,
                    listName: 'rated',
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'New arrivals',
                    onSeeAll: () =>
                        _openList(context, BookListScreen.newArrivals()),
                  ),
                ),
                SliverToBoxAdapter(
                  child: BookHorizontalList(
                    books: books.newArrivals,
                    listName: 'new',
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Popular authors',
                    onSeeAll: () => _openList(context, const AuthorsScreen()),
                  ),
                ),
                SliverToBoxAdapter(child: _AuthorsRow(authors: books.authors)),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'All books (${popular.length})',
                    onSeeAll: () => MainShell.currentTab.value = MainShell.explore,
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  sliver: SliverGrid(
                    gridDelegate: bookGridDelegate,
                    delegate: SliverChildBuilderDelegate(
                      (context, i) =>
                          BookGridCard(book: popular[i], listName: 'all'),
                      childCount: popular.length,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static void _openList(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}

class _AdminSeedBanner extends StatelessWidget {
  final bool seeding;
  final VoidCallback onSeed;

  const _AdminSeedBanner({
    required this.seeding,
    required this.onSeed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.library_add_outlined,
              color: AppColors.accent,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Sync these ${sampleBooks.length} books into Firestore?',
                style: AppTheme.body(13, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: seeding ? null : onSeed,
              child: Text(seeding ? 'Loading…' : 'Sync now'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cartCount = context.select<CartProvider, int>((c) => c.count);
    final name = auth.isLoggedIn ? auth.displayName.split(' ').first : 'Reader';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.auto_stories_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${greeting()}, $name',
                  style: AppTheme.body(13, color: AppColors.muted),
                ),
                Text('Paper & Ink', style: AppTheme.heading(23)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => MainShell.currentTab.value = MainShell.cart,
            child: Container(
              width: 44,
              height: 44,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: Center(
                child: Badge(
                  isLabelVisible: cartCount > 0,
                  backgroundColor: AppColors.accent,
                  label: Text(cartCount > 99 ? '99+' : '$cartCount'),
                  child: const Icon(
                    Icons.shopping_bag_outlined,
                    color: AppColors.primary,
                    size: 21,
                  ),
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => MainShell.currentTab.value = MainShell.profile,
            child: auth.isLoggedIn
                ? InitialsAvatar(
                    text: initials(auth.displayName),
                    seed: auth.displayName,
                    size: 44,
                  )
                : Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.soft,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.primary,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Looks like a search box; tapping it opens the Explore tab.
class _SearchBox extends StatelessWidget {
  const _SearchBox();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: GestureDetector(
        onTap: () {
          MainShell.currentTab.value = MainShell.explore;
          MainShell.focusSearch.value++;
        },
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: AppColors.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Search title, author or genre',
                  style: AppTheme.body(14.5, color: AppColors.muted),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoStrip extends StatelessWidget {
  const _PromoStrip();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.local_shipping_outlined,
              size: 18,
              color: AppColors.success,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Free delivery on orders of Rs. 3,000 or more',
                style: AppTheme.body(12.5, weight: FontWeight.w600),
              ),
            ),
            Text(
              'Fast COD',
              style: AppTheme.body(
                12,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Big banner that slides through a few bestsellers automatically.
class _FeaturedCarousel extends StatefulWidget {
  final List<Book> books;
  const _FeaturedCarousel({required this.books});

  @override
  State<_FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<_FeaturedCarousel> {
  PageController? _controller;
  double _viewportFraction = 0.92;
  Timer? _timer;
  int _page = 0;

  double _fractionForWidth(double width) {
    if (width >= 1100) return 0.36;
    if (width >= 700) return 0.52;
    return 0.92;
  }

  PageController _ensureController(double width) {
    final target = _fractionForWidth(width);
    if (_controller == null || _viewportFraction != target) {
      _viewportFraction = target;
      _controller?.dispose();
      _controller = PageController(
        viewportFraction: target,
        initialPage: _page,
      );
    }
    return _controller!;
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      final controller = _controller;
      if (!mounted ||
          controller == null ||
          !controller.hasClients ||
          widget.books.length < 2) {
        return;
      }
      final next = (_page + 1) % widget.books.length;
      controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.books.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final controller = _ensureController(constraints.maxWidth);
        return Column(
          children: [
            SizedBox(
              height: 204,
              child: PageView.builder(
                controller: controller,
                itemCount: widget.books.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _FeaturedCard(book: widget.books[i]),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.books.length, (i) {
                final active = i == _page;
                return GestureDetector(
                  onTap: () => controller.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOut,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final Book book;
  const _FeaturedCard({required this.book});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.pick(book.title);
    final heroTag = 'featured-${book.id}';

    return GestureDetector(
      onTap: () => openBook(context, book, heroTag: heroTag),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, Color.lerp(color, Colors.black, 0.44)!],
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              right: -30,
              bottom: -40,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                '★ Bestseller',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (book.ratingCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${book.rating.toStringAsFixed(1)} ★',
                                  style: const TextStyle(
                                    color: AppColors.gold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.heading(20.5, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'by ${book.author}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Shop now · ${formatPrice(book.price)}',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Transform.rotate(
                    angle: 0.05,
                    child: Hero(
                      tag: heroTag,
                      child: BookCover(
                        imageUrl: book.coverUrl,
                        title: book.title,
                        author: book.author,
                        width: 100,
                        height: 150,
                        radius: 10,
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
  }
}

class _GenreChips extends StatelessWidget {
  final List<String> genres;
  final Map<String, int> counts;
  const _GenreChips({required this.genres, required this.counts});

  static IconData iconFor(String genre) {
    final g = genre.toLowerCase();
    if (g.contains('fantasy')) return Icons.auto_awesome_rounded;
    if (g.contains('fiction') && g.contains('science')) {
      return Icons.rocket_launch_rounded;
    }
    if (g.contains('science')) return Icons.science_rounded;
    if (g.contains('histor')) return Icons.account_balance_rounded;
    if (g.contains('self') || g.contains('psych')) {
      return Icons.psychology_rounded;
    }
    if (g.contains('mystery') || g.contains('thriller')) {
      return Icons.search_rounded;
    }
    if (g.contains('classic')) return Icons.history_edu_rounded;
    if (g.contains('business')) return Icons.trending_up_rounded;
    if (g.contains('romance')) return Icons.favorite_rounded;
    if (g.contains('biograph')) return Icons.person_outline_rounded;
    return Icons.menu_book_rounded;
  }

  @override
  Widget build(BuildContext context) {
    if (genres.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: SizedBox(
        height: 46,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: genres.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, i) {
            final genre = genres[i];
            final color = AppColors.pick(genre);
            final count = counts[genre] ?? 0;
            return Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BookListScreen.genre(genre),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(iconFor(genre), size: 18, color: color),
                      const SizedBox(width: 8),
                      Text(
                        genre,
                        style: AppTheme.body(13.5, weight: FontWeight.w600),
                      ),
                      if (count > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '$count',
                          style: AppTheme.body(11.5, color: AppColors.muted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AuthorsRow extends StatelessWidget {
  final List<MapEntry<String, int>> authors;
  const _AuthorsRow({required this.authors});

  @override
  Widget build(BuildContext context) {
    final list = authors.take(10).toList();
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final author = list[i];
          return GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BookListScreen.author(author.key),
              ),
            ),
            child: SizedBox(
              width: 76,
              child: Column(
                children: [
                  InitialsAvatar(
                    text: initials(author.key),
                    seed: author.key,
                    size: 64,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    author.key,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(11.5, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: double.infinity, height: 196, radius: 24),
          SizedBox(height: 20),
          Row(
            children: [
              SkeletonBox(width: 100, height: 42),
              SizedBox(width: 10),
              SkeletonBox(width: 90, height: 42),
              SizedBox(width: 10),
              SkeletonBox(width: 80, height: 42),
            ],
          ),
          SizedBox(height: 26),
          SkeletonBox(width: 140, height: 22, radius: 6),
          SizedBox(height: 16),
          Row(
            children: [
              SkeletonBox(width: 150, height: 230),
              SizedBox(width: 16),
              SkeletonBox(width: 150, height: 230),
            ],
          ),
        ],
      ),
    );
  }
}
