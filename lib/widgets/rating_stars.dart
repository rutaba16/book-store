import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shows a rating like ★★★★½
class RatingStars extends StatelessWidget {
  final double rating;
  final double size;

  const RatingStars({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final position = i + 1;
        IconData icon;
        if (rating >= position) {
          icon = Icons.star_rounded;
        } else if (rating >= position - 0.5) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return Icon(icon, size: size, color: AppColors.gold);
      }),
    );
  }
}

/// Tap-able stars used when writing a review.
class StarPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  const StarPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final selected = i < value;
        return GestureDetector(
          onTap: () => onChanged(i + 1),
          child: AnimatedScale(
            scale: selected ? 1.0 : 0.85,
            duration: const Duration(milliseconds: 180),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                selected ? Icons.star_rounded : Icons.star_outline_rounded,
                size: size,
                color: selected ? AppColors.gold : AppColors.border,
              ),
            ),
          ),
        );
      }),
    );
  }
}
