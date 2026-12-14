import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shows a book cover from the internet (cached on the phone after the first
/// load). If there is no image or it fails, a nice colored cover is drawn
/// instead – the UI never shows a broken image.
class BookCover extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String author;
  final double? width;
  final double? height;
  final double radius;
  final bool shadow;
  final bool webHtml;

  const BookCover({
    super.key,
    required this.imageUrl,
    required this.title,
    this.author = '',
    this.width,
    this.height,
    this.radius = 12,
    this.shadow = true,
    this.webHtml = true,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = _DrawnCover(title: title, author: author);

    final Widget image;
    if (imageUrl.trim().isEmpty) {
      image = placeholder;
    } else if (kIsWeb && webHtml) {
      image = Image.network(
        imageUrl,
        fit: BoxFit.cover,
        width: width,
        height: height,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: AppColors.soft,
            child: const Center(
              child: Icon(
                Icons.auto_stories_rounded,
                color: AppColors.border,
                size: 26,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stack) => placeholder,
      );
    } else {
      image = CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        width: width,
        height: height,
        fadeInDuration: const Duration(milliseconds: 250),
        placeholder: (context, url) => Container(
          color: AppColors.soft,
          child: const Center(
            child: Icon(
              Icons.auto_stories_rounded,
              color: AppColors.border,
              size: 26,
            ),
          ),
        ),
        errorWidget: (context, url, error) => placeholder,
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(child: image),
            // thin "spine" crease + highlight on the left – looks like a real book
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 5,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.18),
                        Colors.white.withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // subtle page-edge border on the right
            Positioned(
              right: 0,
              top: 2,
              bottom: 2,
              width: 2,
              child: IgnorePointer(
                child: Container(color: Colors.white.withValues(alpha: 0.22)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawnCover extends StatelessWidget {
  final String title;
  final String author;

  const _DrawnCover({required this.title, required this.author});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.pick(title);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.black, 0.38)!],
        ),
      ),
      padding: const EdgeInsets.all(10),
      child: LayoutBuilder(
        builder: (context, box) {
          final small = box.maxWidth < 90;
          return Container(
            padding: EdgeInsets.all(small ? 4 : 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.auto_stories_rounded,
                  color: Colors.white.withValues(alpha: 0.85),
                  size: small ? 14 : 20,
                ),
                const Spacer(),
                Text(
                  title,
                  maxLines: small ? 3 : 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.heading(small ? 10.5 : 14.5, color: Colors.white),
                ),
                if (author.isNotEmpty && !small) ...[
                  const SizedBox(height: 5),
                  Text(
                    author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
