import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/merchant/providers/merchant_providers.dart';
import '../../features/orders/providers/orders_providers.dart';
import '../widgets/app_bottom_nav.dart';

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
        onTap: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
        items: [
          const AppNavItem(icon: Icons.explore_outlined, activeIcon: Icons.explore_rounded, label: 'Keşfet'),
          const AppNavItem(icon: Icons.emoji_events_outlined, activeIcon: Icons.emoji_events_rounded, label: 'Vitrin'),
          AppNavItem(
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long_rounded,
            label: 'Siparişlerim',
            badge: activeOrders,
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
          const AppNavItem(
            icon: Icons.qr_code_scanner_rounded,
            activeIcon: Icons.qr_code_scanner_rounded,
            label: 'Teslim et',
          ),
          const AppNavItem(icon: Icons.bar_chart_rounded, activeIcon: Icons.bar_chart_rounded, label: 'Analitik'),
          const AppNavItem(icon: Icons.storefront_outlined, activeIcon: Icons.storefront_rounded, label: 'İşletmem'),
        ],
      ),
    );
  }
}
