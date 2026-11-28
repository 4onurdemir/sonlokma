import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/guide/guide_keys.dart';
import '../../features/merchant/providers/merchant_providers.dart';
import '../../features/orders/providers/orders_providers.dart';
import '../widgets/app_bottom_nav.dart';
import 'auth_redirect.dart';
import 'routes.dart';

/// Müşteri alt menüsü (şartname §0.2, tasarım sırası): Keşfet · Vitrin · Siparişlerim · Profil.
/// Her sekme kendi geri yığınını tutar; aynı sekmeye ikinci dokunuş köke döner.
class CustomerShell extends ConsumerWidget {
  const CustomerShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeOrders = ref.watch(activeOrderCountProvider).value ?? 0;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: (i) {
          // Misafir: Siparişlerim ve Profil giriş ister (girişten sonra o sekme açılır).
          if (i >= 2 && !requireLogin(context, returnTo: i == 2 ? AppRoutes.orders : AppRoutes.profile)) return;
          navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex);
        },
        items: [
          const AppNavItem(icon: Icons.explore_outlined, activeIcon: Icons.explore_rounded, label: 'Keşfet'),
          const AppNavItem(icon: Icons.emoji_events_outlined, activeIcon: Icons.emoji_events_rounded, label: 'Vitrin'),
          AppNavItem(
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long_rounded,
            label: 'Siparişlerim',
            badge: activeOrders,
            key: GuideKeys.ordersTab,
          ),
          const AppNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profil'),
        ],
      ),
    );
  }
}

/// Esnaf alt menüsü (şartname §0.3): Ana sayfa · Siparişler · [Teslim et] · Analitik · İşletmem.
class MerchantShell extends ConsumerWidget {
  const MerchantShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingMerchantOrderCountProvider).value ?? 0;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: navigationShell.currentIndex,
        featuredIndex: 2,
        onTap: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
        items: [
          const AppNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Ana sayfa'),
          AppNavItem(
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long_rounded,
            label: 'Siparişler',
            badge: pending,
          ),
          AppNavItem(
            icon: Icons.qr_code_scanner_rounded,
            activeIcon: Icons.qr_code_scanner_rounded,
            label: 'Teslim et',
            key: GuideKeys.deliverTab,
          ),
          const AppNavItem(icon: Icons.bar_chart_rounded, activeIcon: Icons.bar_chart_rounded, label: 'Analitik'),
          AppNavItem(
            icon: Icons.storefront_outlined,
            activeIcon: Icons.storefront_rounded,
            label: 'İşletmem',
            key: GuideKeys.businessTab,
          ),
        ],
      ),
    );
  }
}
