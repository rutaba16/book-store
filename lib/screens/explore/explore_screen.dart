import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/book_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/book_cards.dart';
import '../../widgets/common.dart';
import '../main_shell.dart';

/// Search by title / author / genre, filter by genre, price & stock, and sort.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  String _query = '';
  String? _genre; // null = all genres
  SortOption _sort = SortOption.popular;
  PriceFilter _priceFilter = PriceFilter.all;
  bool _inStockOnly = false;

  int get _activeFilterCount =>
      (_priceFilter != PriceFilter.all ? 1 : 0) + (_inStockOnly ? 1 : 0);

  @override
  void initState() {
    super.initState();
    MainShell.focusSearch.addListener(_onFocusRequest);
  }

  @override
  void dispose() {
    MainShell.focusSearch.removeListener(_onFocusRequest);
    _debounce?.cancel();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onFocusRequest() {
    // Wait for the tab to become visible, then open the keyboard.
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _focus.requestFocus();
    });
  }

  /// Wait until the user stops typing for a moment before searching.
  void _onTyping(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = text);
    });
  }

  void _clearSearch() {
    _search.clear();
    _debounce?.cancel();
    setState(() => _query = '');
  }

  void _resetAll() {
    _clearSearch();
    setState(() {
      _genre = null;
      _priceFilter = PriceFilter.all;
      _inStockOnly = false;
      _sort = SortOption.popular;
    });
  }

  Future<void> _openFilterSheet() async {
    var tempSort = _sort;
    var tempPrice = _priceFilter;
    var tempStock = _inStockOnly;

    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sort & filter',
                          style: AppTheme.heading(22),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setSheetState(() {
                          tempSort = SortOption.popular;
                          tempPrice = PriceFilter.all;
                          tempStock = false;
                        }),
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Price range',
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in PriceFilter.values)
                        ChoiceChip(
                          label: Text(p.label),
                          selected: tempPrice == p,
                          showCheckmark: false,
                          selectedColor: AppColors.primary,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.border),
                          labelStyle: TextStyle(
                            color: tempPrice == p ? Colors.white : AppColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => tempPrice = p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'In stock only',
                      style: AppTheme.body(14.5, weight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Hide books that are currently sold out',
                      style: AppTheme.body(12.5, color: AppColors.muted),
                    ),
                    value: tempStock,
                    onChanged: (v) => setSheetState(() => tempStock = v),
                  ),
                  const Divider(height: 20),
                  Text(
                    'Sort by',
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final option in SortOption.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SelectableCard(
                        selected: option == tempSort,
                        onTap: () => setSheetState(() => tempSort = option),
                        child: Text(
                          option.label,
                          style: AppTheme.body(15, weight: FontWeight.w600),
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Apply filters',
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (apply == true && mounted) {
      setState(() {
        _sort = tempSort;
        _priceFilter = tempPrice;
        _inStockOnly = tempStock;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookProvider>();
    final results = provider.search(
      query: _query,
      genre: _genre,
      sort: _sort,
      priceFilter: _priceFilter,
      inStockOnly: _inStockOnly,
    );
    final genres = provider.genres;

    return SafeArea(
      bottom: false,
      child: ResponsiveCenter(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Explore', style: AppTheme.heading(30)),
                      ),
                      if (_genre != null ||
                          _query.isNotEmpty ||
                          _activeFilterCount > 0)
                        TextButton(
                          onPressed: _resetAll,
                          child: const Text('Clear all'),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _search,
                          focusNode: _focus,
                          onChanged: _onTyping,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Title, author or genre',
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.muted,
                            ),
                            suffixIcon: ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _search,
                              builder: (_, value, _) => value.text.isEmpty
                                  ? const SizedBox.shrink()
                                  : IconButton(
                                      onPressed: _clearSearch,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: AppColors.muted,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Badge(
                        isLabelVisible: _activeFilterCount > 0,
                        backgroundColor: AppColors.accent,
                        label: Text('$_activeFilterCount'),
                        child: Material(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _openFilterSheet,
                            child: const SizedBox(
                              width: 54,
                              height: 54,
                              child: Icon(
                                Icons.tune_rounded,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 62,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    children: [
                      _GenreChip(
                        label: 'All',
                        selected: _genre == null,
                        onTap: () => setState(() => _genre = null),
                      ),
                      for (final g in genres)
                        _GenreChip(
                          label: g,
                          selected: _genre == g,
                          onTap: () =>
                              setState(() => _genre = _genre == g ? null : g),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${results.length} ${results.length == 1 ? 'book' : 'books'}',
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w700,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _openFilterSheet,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.swap_vert_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _sort.label,
                              style: AppTheme.body(
                                13,
                                weight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (provider.loading)
                const SliverToBoxAdapter(child: BookGridSkeleton())
              else if (results.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No books found',
                    message: _query.isEmpty
                        ? 'No books match the selected filters right now.'
                        : 'Nothing matches "$_query". Try another word or clear filters.',
                    buttonText: 'Clear filters',
                    onButton: _resetAll,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverGrid(
                    gridDelegate: bookGridDelegate,
                    delegate: SliverChildBuilderDelegate(
                      (context, i) =>
                          BookGridCard(book: results[i], listName: 'explore'),
                      childCount: results.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GenreChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GenreChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: AppTheme.body(
              13.5,
              weight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.text,
            ),
          ),
        ),
      ),
    );
  }
}
