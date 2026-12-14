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

/// Add a new book, or edit one when [book] is given.
class BookFormScreen extends StatefulWidget {
  final Book? book;
  const BookFormScreen({super.key, this.book});

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Book? _old = widget.book;

  late final _title = TextEditingController(text: _old?.title ?? '');
  late final _author = TextEditingController(text: _old?.author ?? '');
  late final _genre = TextEditingController(text: _old?.genre ?? '');
  late final _price = TextEditingController(
    text: _old == null ? '' : _old.price.toStringAsFixed(0),
  );
  late final _stock = TextEditingController(
    text: _old == null ? '' : '${_old.stock}',
  );
  late final _pages = TextEditingController(
    text: _old == null ? '' : '${_old.pages}',
  );
  late final _language = TextEditingController(
    text: _old?.language ?? 'English',
  );
  late final _cover = TextEditingController(text: _old?.coverUrl ?? '');
  late final _description = TextEditingController(
    text: _old?.description ?? '',
  );
  late DateTime _releaseDate = _old?.releaseDate ?? DateTime.now();
  late bool _isBestseller = _old?.isBestseller ?? false;
  bool _saving = false;

  bool get _isEditing => _old != null;

  @override
  void dispose() {
    for (final c in [
      _title,
      _author,
      _genre,
      _price,
      _stock,
      _pages,
      _language,
      _cover,
      _description,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _releaseDate,
      firstDate: DateTime(1500),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked != null) setState(() => _releaseDate = picked);
  }

  String? _number(String? v, String field) {
    final n = double.tryParse((v ?? '').trim());
    if (n == null) return 'Enter $field as a number';
    if (n < 0) return '$field cannot be negative';
    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final book = Book(
      id: _old?.id ?? '',
      title: _title.text.trim(),
      author: _author.text.trim(),
      genre: _genre.text.trim(),
      description: _description.text.trim(),
      coverUrl: _cover.text.trim(),
      language: _language.text.trim().isEmpty
          ? 'English'
          : _language.text.trim(),
      price: double.parse(_price.text.trim()),
      stock: double.parse(_stock.text.trim()).round(),
      pages: double.tryParse(_pages.text.trim())?.round() ?? 0,
      isBestseller: _isBestseller,
      releaseDate: _releaseDate,
      // These are kept as they are (not edited here):
      rating: _old?.rating ?? 0,
      ratingCount: _old?.ratingCount ?? 0,
      soldCount: _old?.soldCount ?? 0,
      createdAt: _old?.createdAt ?? DateTime.now(),
    );

    setState(() => _saving = true);
    final error = await runSafely(
      () => _isEditing
          ? AdminService.updateBook(book)
          : AdminService.addBook(book),
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      showMessage(context, error, error: true);
      return;
    }
    showMessage(
      context,
      _isEditing ? 'Book updated' : 'Book added to the store',
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final genres = context.read<BookProvider>().genres;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit book' : 'Add book')),
      body: ResponsiveCenter(
        child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            // Live cover preview
            Center(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _cover,
                builder: (_, value, _) =>
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _title,
                      builder: (_, titleValue, _) => BookCover(
                        imageUrl: value.text.trim(),
                        title: titleValue.text.isEmpty
                            ? 'Book title'
                            : titleValue.text,
                        width: 120,
                        height: 180,
                      ),
                    ),
              ),
            ),
            const SizedBox(height: 24),
            AppTextField(
              controller: _title,
              label: 'Title',
              textInputAction: TextInputAction.next,
              validator: (v) => validateRequired(v, 'the title'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _author,
              label: 'Author',
              textInputAction: TextInputAction.next,
              validator: (v) => validateRequired(v, 'the author'),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _genre,
              label: 'Genre',
              hint: 'e.g. Fiction',
              textInputAction: TextInputAction.next,
              validator: (v) => validateRequired(v, 'the genre'),
            ),
            if (genres.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final g in genres)
                    ActionChip(
                      label: Text(g, style: const TextStyle(fontSize: 12)),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.border),
                      onPressed: () => setState(() => _genre.text = g),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _price,
                    label: 'Price (Rs.)',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (v) => _number(v, 'Price'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppTextField(
                    controller: _stock,
                    label: 'Stock',
                    keyboardType: TextInputType.number,
                    validator: (v) => _number(v, 'Stock'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _pages,
                    label: 'Pages',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppTextField(controller: _language, label: 'Language'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Release date',
              style: AppTheme.body(13, weight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            SoftCard(
              onTap: _pickDate,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  const Icon(Icons.event_outlined, color: AppColors.muted),
                  const SizedBox(width: 12),
                  Expanded(child: Text(formatDate(_releaseDate))),
                  const Icon(
                    Icons.edit_calendar_outlined,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _cover,
              label: 'Cover image URL',
              hint: 'https://…',
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _description,
              label: 'Description',
              maxLines: 5,
              validator: (v) => validateRequired(v, 'a description'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mark as bestseller'),
              subtitle: const Text('Shows in the Bestsellers section'),
              value: _isBestseller,
              onChanged: (v) => setState(() => _isBestseller = v),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: _isEditing ? 'Save changes' : 'Add book',
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
        ),
      ),
    );
  }
}
