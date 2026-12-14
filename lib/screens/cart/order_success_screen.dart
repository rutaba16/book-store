import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../main_shell.dart';
import '../orders/order_details_screen.dart';

class OrderSuccessScreen extends StatelessWidget {
  final String orderId;
  const OrderSuccessScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    final shortId = orderId.length > 6
        ? orderId.substring(0, 6).toUpperCase()
        : orderId;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              // Pop-in check mark animation
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.elasticOut,
                builder: (context, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 52,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text('Order placed!', style: AppTheme.heading(30)),
              const SizedBox(height: 10),
              Text(
                'Thank you for shopping with us. Your order #$shortId is on '
                'its way to being packed. You can track it any time.',
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  15,
                  color: AppColors.muted,
                ).copyWith(height: 1.5),
              ),
              const Spacer(),
              AppButton(
                label: 'Track my order',
                icon: Icons.local_shipping_outlined,
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => OrderDetailsScreen(orderId: orderId),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Continue shopping',
                outlined: true,
                onPressed: () => MainShell.goToTab(context, MainShell.home),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
