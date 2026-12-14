import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/book_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'cart/cart_screen.dart';
import 'explore/explore_screen.dart';
import 'home/home_screen.dart';
import 'profile/profile_screen.dart';
import 'wishlist/wishlist_screen.dart';

/// The main screen with the bottom navigation bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  /// Other screens can switch tabs with MainShell.goToTab(context, 3).
  static final ValueNotifier<int> currentTab = ValueNotifier<int>(0);

  /// Asks the Explore tab to focus its search box.
  static final ValueNotifier<int> focusSearch = ValueNotifier<int>(0);

  static const home = 0, explore = 1, wishlist = 2, cart = 3, profile = 4;

  static void goToTab(BuildContext context, int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    currentTab.value = index;
  }

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _pages = [
    HomeScreen(),
    ExploreScreen(),
    WishlistScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final offline = context.select<BookProvider, bool>((b) => b.isOffline);

    return ValueListenableBuilder<int>(
      valueListenable: MainShell.currentTab,
      builder: (context, index, _) {
        return Scaffold(
          body: Column(
            children: [
              // Keep the banner below the status bar.
              if (offline) SizedBox(height: MediaQuery.of(context).padding.top),
              OfflineBanner(visible: offline),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: offline,
                  child: IndexedStack(index: index, children: _pages),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _BottomBar(
            index: index,
            onTap: (i) => MainShell.currentTab.value = i,
          ),
        );
      },
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;

  const _BottomBar({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cartCount = context.select<CartProvider, int>((c) => c.count);
    final wishCount = context.select<WishlistProvider, int>((w) => w.count);

    final items = [
      (Icons.home_outlined, Icons.home_rounded, 'Home', 0),
      (Icons.search_rounded, Icons.search_rounded, 'Explore', 0),
      (
        Icons.favorite_border_rounded,
        Icons.favorite_rounded,
        'Wishlist',
        wishCount,
      ),
      (
        Icons.shopping_bag_outlined,
        Icons.shopping_bag_rounded,
        'Cart',
        cartCount,
      ),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Profile', 0),
    ];

    return Container(
      color: AppColors.background,
      child: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primaryDark,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavItem(
                    icon: items[i].$1,
                    activeIcon: items[i].$2,
                    label: items[i].$3,
                    badge: items[i].$4,
                    selected: index == i,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 8),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: selected
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: badge > 0,
              backgroundColor: AppColors.accent,
              label: Text(badge > 99 ? '99+' : '$badge'),
              child: Icon(
                selected ? activeIcon : icon,
                color: selected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.55),
                size: 24,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
