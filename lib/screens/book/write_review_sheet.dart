import 'package:material_ui/material_ui.dart';

import '../../services/db.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/rating_stars.dart';

/// Opens the "write a review" sheet. Returns true when the review was saved.
Future<bool?> showWriteReviewSheet(
  BuildContext context, {
  required Future<void> Function(int rating, String comment) onSubmit,
  required String bookTitle,
  int initialRating = 0,
  String initialComment = '',
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _WriteReviewSheet(
      onSubmit: onSubmit,
      bookTitle: bookTitle,
      initialRating: initialRating,
      initialComment: initialComment,
    ),
  );
}

class _WriteReviewSheet extends StatefulWidget {
  final Future<void> Function(int rating, String comment) onSubmit;
  final String bookTitle;
  final int initialRating;
  final String initialComment;

  const _WriteReviewSheet({
    required this.onSubmit,
    required this.bookTitle,
    required this.initialRating,
    required this.initialComment,
  });

  @override
  State<_WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends State<_WriteReviewSheet> {
  late int _rating = widget.initialRating;
  late final _comment = TextEditingController(text: widget.initialComment);
  bool _saving = false;

  static const _labels = ['', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_rating == 0) {
      showMessage(
        context,
        'Please tap the stars to give a rating',
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    final error = await runSafely(
      () => widget.onSubmit(_rating, _comment.text.trim()),
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      showMessage(context, error, error: true);
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + keyboard),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Rate this book',
              textAlign: TextAlign.center,
              style: AppTheme.heading(24),
            ),
            const SizedBox(height: 4),
            Text(
              widget.bookTitle,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(14, color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            StarPicker(
              value: _rating,
              onChanged: (v) => setState(() => _rating = v),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 20,
              child: Text(
                _labels[_rating],
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  14,
                  weight: FontWeight.w700,
                  color: AppColors.gold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _comment,
              label: 'Your review (optional)',
              hint: 'What did you like or dislike?',
              maxLines: 4,
            ),
            const SizedBox(height: 22),
            AppButton(
              label: 'Submit review',
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
