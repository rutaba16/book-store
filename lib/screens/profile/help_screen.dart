import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// In-app user guide: a quick "how to" and common questions.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _steps = [
    (
      Icons.search_rounded,
      'Find a book',
      'Browse the Home page or use Explore to search by title, author or genre. Use the filter button to sort by price, popularity or release date.',
    ),
    (
      Icons.favorite_border_rounded,
      'Save it for later',
      'Tap the heart on any book to add it to your Wishlist.',
    ),
    (
      Icons.add_shopping_cart_rounded,
      'Add to cart',
      'Open a book and tap "Add to cart". Change quantities or swipe left to remove items in the Cart tab.',
    ),
    (
      Icons.lock_outline_rounded,
      'Checkout',
      'Pick a delivery address and a payment method, check the summary and tap "Place order".',
    ),
    (
      Icons.local_shipping_outlined,
      'Track your order',
      'Go to Profile → My orders to see live status updates for every order.',
    ),
    (
      Icons.rate_review_outlined,
      'Share your thoughts',
      'Rate and review books you have read, and like reviews that helped you.',
    ),
  ];

  static const _faqs = [
    (
      'Do I need an account to browse?',
      'No. Anyone can browse and search books. You need an account to use the cart, wishlist, reviews and orders.',
    ),
    (
      'I forgot my password. What now?',
      'On the login screen tap "Forgot password?" and enter your email. We will send you a link to set a new one.',
    ),
    (
      'How much is delivery?',
      'Delivery is Rs. 250, and FREE for orders of Rs. 3,000 or more.',
    ),
    (
      'Which payment methods can I use?',
      'Cash on Delivery is always available. You can also save a card, JazzCash or EasyPaisa account under Profile → Payment methods.',
    ),
    (
      'Can I cancel an order?',
      'Yes, while the order status is "Placed". Open the order from My orders and tap "Cancel order".',
    ),
    (
      'What do the order statuses mean?',
      'Placed → we received it. Confirmed → it is being packed. Shipped → it left our store. Out for delivery → the rider is on the way. Delivered → enjoy your books!',
    ),
    (
      'Does the app work without internet?',
      'You can still open the app and see books you have already loaded. Changes to your cart or wishlist are saved and synced when you are back online. Placing an order needs internet.',
    ),
    (
      'Is my card information safe?',
      'We only save the last 4 digits of a card, never the full number or PIN.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & FAQs')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('How it works', style: AppTheme.heading(20)),
          const SizedBox(height: 12),
          for (var i = 0; i < _steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _steps[i].$1,
                        color: AppColors.primary,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${i + 1}. ${_steps[i].$2}',
                            style: AppTheme.body(15, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _steps[i].$3,
                            style: AppTheme.body(
                              13.5,
                              color: AppColors.muted,
                            ).copyWith(height: 1.45),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          Text('Frequently asked questions', style: AppTheme.heading(20)),
          const SizedBox(height: 12),
          for (final faq in _faqs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Colors.white,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: Theme(
                  // removes the default divider lines of ExpansionTile
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    iconColor: AppColors.primary,
                    collapsedIconColor: AppColors.muted,
                    title: Text(
                      faq.$1,
                      style: AppTheme.body(14.5, weight: FontWeight.w700),
                    ),
                    children: [
                      Text(
                        faq.$2,
                        style: AppTheme.body(
                          14,
                          color: AppColors.muted,
                        ).copyWith(height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          SoftCard(
            color: AppColors.soft,
            child: Row(
              children: [
                const Icon(
                  Icons.support_agent_rounded,
                  color: AppColors.primary,
                  size: 30,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Still need help? Email us at support@paperandink.pk',
                    style: AppTheme.body(14, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
