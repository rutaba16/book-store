import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/book.dart';
import '../../providers/book_provider.dart';
import '../../services/admin_service.dart';
import '../../services/db.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/common.dart';
import 'book_form_screen.dart';

enum BookAdminFilter { all, lowStock, outOfStock, bestsellers }

extension BookAdminFilterLabel on BookAdminFilter {
  String get label {
    switch (this) {
      case BookAdminFilter.all:
        return 'All';
      case BookAdminFilter.lowStock:
        return 'Low stock';
      case BookAdminFilter.outOfStock:
        return 'Out of stock';
      case BookAdminFilter.bestsellers:
        return 'Bestsellers';
    }
  }
}

class AdminBooksScreen extends StatefulWidget {
  final BookAdminFilter initialFilter;
  const AdminBooksScreen({super.key, this.initialFilter = BookAdminFilter.all});

  @override
  State<AdminBooksScreen> createState() => _AdminBooksScreenState();
}

class _AdminBooksScreenState extends State<AdminBooksScreen> {
  String _query = '';
  late BookAdminFilter _filter = widget.initialFilter;
  final Set<String> _deleting = {};

  Future<void> _delete(Book book) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete "${book.title}"?',
      message:
          'The book will be removed from the store. This cannot be undone.',
      confirmText: 'Delete',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _deleting.add(book.id));
    final error = await runSafely(() => AdminService.deleteBook(book.id));
    if (!mounted) return;
    setState(() => _deleting.remove(book.id));
    showMessage(context, error ?? 'Book deleted', error: error != null);
  }

  void _openForm([Book? book]) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => BookFormScreen(book: book)));
  }

  bool _matchesFilter(Book b) {
    switch (_filter) {
      case BookAdminFilter.all:
        return true;
      case BookAdminFilter.lowStock:
        return b.stock > 0 && b.stock <= 5;
      case BookAdminFilter.outOfStock:
        return b.stock <= 0;
      case BookAdminFilter.bestsellers:
        return b.isBestseller;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookProvider = context.watch<BookProvider>();
    final searched = bookProvider.search(
      query: _query,
      sort: SortOption.newest,
    );
    final shown = searched.where(_matchesFilter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Manage books')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add book'),
      ),
      body: ResponsiveCenter(
        child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search books by title, author or genre',
                prefixIcon: Icon(Icons.search_rounded, color: AppColors.muted),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
              children: [
                for (final f in BookAdminFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.label),
                      selected: _filter == f,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.border),
                      labelStyle: TextStyle(
                        color: _filter == f ? Colors.white : AppColors.text,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          if (!bookProvider.hasSeededCatalog)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: SoftCard(
                color: AppColors.gold.withValues(alpha: 0.08),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: Color(0xFFB7791F),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Showing built-in sample books until you sync them on the Admin panel.',
                        style: AppTheme.body(12.5, color: AppColors.text),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: shown.isEmpty
                ? EmptyState(
                    icon: Icons.library_books_outlined,
                    title: _filter == BookAdminFilter.all
                        ? 'No books'
                        : 'No ${_filter.label.toLowerCase()} books',
                    message: _filter == BookAdminFilter.all
                        ? 'Tap "Add book" or load the sample books from the dashboard.'
                        : 'Try switching the filter or clearing your search.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final b = shown[i];
                      return SoftCard(
                        padding: const EdgeInsets.all(10),
                        onTap: () => _openForm(b),
                        child: Row(
                          children: [
                            BookCover(
                              imageUrl: b.coverUrl,
                              title: b.title,
                              width: 50,
                              height: 74,
                              radius: 8,
                              shadow: false,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    b.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(
                                      14.5,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${b.author} · ${b.genre}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(
                                      12.5,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${formatPrice(b.price)} · Stock ${b.stock} · Sold ${b.soldCount}',
                                    style: AppTheme.body(
                                      12.5,
                                      weight: FontWeight.w600,
                                      color: b.stock <= 5
                                          ? AppColors.danger
                                          : AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _deleting.contains(b.id)
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : IconButton(
                                    onPressed: () => _delete(b),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.danger,
                                    ),
                                  ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
        ),
      ),
    );
  }
}
