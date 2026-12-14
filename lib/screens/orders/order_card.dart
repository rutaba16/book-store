import 'package:material_ui/material_ui.dart';

import '../../models/book_order.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/common.dart';

/// Order summary card, used in "My orders" and in the admin orders list.
class OrderCard extends StatelessWidget {
  final BookOrder order;
  final VoidCallback onTap;
  final bool showCustomer;

  const OrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.showCustomer = false,
  });

  @override
  Widget build(BuildContext context) {
    final covers = order.items.take(3).toList();

    return SoftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order ${order.shortId}',
                      style: AppTheme.body(15.5, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      showCustomer
                          ? '${order.userName.isNotEmpty ? order.userName : (order.userEmail.isNotEmpty ? order.userEmail : 'Customer')} · ${formatDate(order.createdAt)}'
                          : formatDateTime(order.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(12.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // Overlapping mini covers
              if (covers.isNotEmpty) ...[
                SizedBox(
                  width: 44.0 + (covers.length - 1) * 26,
                  height: 62,
                  child: Stack(
                    children: [
                      for (var i = 0; i < covers.length; i++)
                        Positioned(
                          left: i * 26.0,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: BookCover(
                              imageUrl: covers[i].coverUrl,
                              title: covers[i].title,
                              width: 40,
                              height: 58,
                              radius: 6,
                              shadow: false,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.items.isEmpty
                          ? 'Order items'
                          : order.items.map((i) => i.title).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(13.5, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${order.itemCount} ${order.itemCount == 1 ? 'item' : 'items'} · ${formatPrice(order.total)}',
                      style: AppTheme.body(13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ],
      ),
    );
  }
}
