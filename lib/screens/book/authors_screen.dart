import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/book_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';
import 'book_list_screen.dart';

/// Books grouped by author.
class AuthorsScreen extends StatelessWidget {
  const AuthorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authors = context.watch<BookProvider>().authors;

    return Scaffold(
      appBar: AppBar(title: const Text('Authors')),
      body: ResponsiveCenter(
        child: authors.isEmpty
            ? const EmptyState(
              icon: Icons.person_search_rounded,
              title: 'No authors yet',
              message: 'Authors will show here once books are added.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              itemCount: authors.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final a = authors[i];
                return SoftCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BookListScreen.author(a.key),
                    ),
                  ),
                  child: Row(
                    children: [
                      InitialsAvatar(
                        text: initials(a.key),
                        seed: a.key,
                        size: 50,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.key,
                              style: AppTheme.body(
                                15.5,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${a.value} ${a.value == 1 ? 'book' : 'books'}',
                              style: AppTheme.body(13, color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                  );
                },
              ),
      ),
    );
  }
}
