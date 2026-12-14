import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/book.dart';
import '../../providers/book_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/book_cards.dart';
import '../../widgets/common.dart';

/// One screen for every "list of books" page: a genre, an author,
/// bestsellers or new arrivals. The list stays live – if the admin adds a
/// book it appears here straight away.
class BookListScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final String listName;
  final List<Book> Function(BookProvider provider) pick;

  const BookListScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.listName,
    required this.pick,
  });

  factory BookListScreen.genre(String genre) => BookListScreen(
    title: genre,
    subtitle: 'Genre',
    listName: 'genre',
    pick: (p) => p.byGenre(genre),
  );

  factory BookListScreen.author(String author) => BookListScreen(
    title: author,
    subtitle: 'Author',
    listName: 'author',
    pick: (p) => p.byAuthor(author),
  );

  factory BookListScreen.bestsellers() => BookListScreen(
    title: 'Bestsellers',
    subtitle: 'What everyone is reading',
    listName: 'best-list',
    pick: (p) => p.bestsellers,
  );

  factory BookListScreen.newArrivals() => BookListScreen(
    title: 'New arrivals',
    subtitle: 'Fresh on our shelves',
    listName: 'new-list',
    pick: (p) => p.newArrivals,
  );

  factory BookListScreen.topRated() => BookListScreen(
    title: 'Top rated',
    subtitle: 'Loved by readers',
    listName: 'top-rated-list',
    pick: (p) => p.topRated,
  );

  @override
  Widget build(BuildContext context) {
    final books = pick(context.watch<BookProvider>());

    return Scaffold(
      body: ResponsiveCenter(
        child: CustomScrollView(
          slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 130,
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsetsDirectional.only(
                start: 56,
                bottom: 14,
              ),
              title: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.heading(22),
              ),
              background: Padding(
                padding: const EdgeInsets.fromLTRB(56, 0, 20, 52),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    '${subtitle.toUpperCase()} · ${books.length} BOOKS',
                    style: AppTheme.body(
                      11.5,
                      weight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (books.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.menu_book_rounded,
                title: 'Nothing here yet',
                message: 'No books in this list right now. Check back soon!',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              sliver: SliverGrid(
                gridDelegate: bookGridDelegate,
                delegate: SliverChildBuilderDelegate(
                  (context, i) =>
                      BookGridCard(book: books[i], listName: listName),
                  childCount: books.length,
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}
