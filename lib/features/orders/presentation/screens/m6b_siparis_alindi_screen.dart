import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/orders_providers.dart';
import '../widgets/tr_time.dart';
import '../widgets/ui_bits.dart';

/// M6.b Sipariş alındı. Geri tuşu Keşfet'e döner (ödemeye dönülmez).
class M6bSiparisAlindiScreen extends ConsumerWidget {
  const M6bSiparisAlindiScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(orderProvider(orderId));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.discover);
      },
      child: Scaffold(
        body: SafeArea(
          child: AsyncView(
            value: value,
            onRetry: () => ref.invalidate(orderProvider(orderId)),
            data: (o) {
              final business = o.order.business?.displayName;
              final branch = o.order.branch?.name;
              return Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 56, AppSpacing.page, 16),
                child: Column(
                  children: [
                    Container(
                      width: 112,
                      height: 112,
                      decoration: const BoxDecoration(color: AppColors.okSoft, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: const BoxDecoration(color: AppColors.ok, shape: BoxShape.circle),
                        child: const Icon(Icons.check_rounded, size: 44, color: Colors.white, weight: 700),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text('Siparişin alındı!', style: AppTextStyles.h1, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    AppCard(
                      child: Column(
                        children: [
                          KvRow('Teslim', Fmt.pickupWindow(o.pickupStart, o.pickupEnd)),
                          if (business != null) KvRow('Nereden', [business, ?branch].join(', ')),
                          KvRow('Sipariş no', '#${o.order.publicCode}'),
                          KvRow('Ödenen', Fmt.money(o.order.total), total: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    NoteBox(
                      icon: Icons.qr_code_2_rounded,
                      text: [
                        "Dükkâna gelince \"Dükkândayım\"a bas, QR'ını göster.",
                        if (o.canCancel && o.cancelDeadline != null)
                          '${TrTime.dative(o.cancelDeadline!)} kadar ücretsiz iptal edebilirsin.',
                      ].join(' '),
                    ),
                    const Spacer(),
                    AppButton(
                      label: 'Siparişi gör',
                      // Önce Siparişlerim: detaydan geri dönülebilsin (yalnız `go` yığını boşaltır, geri tuşu uygulamayı kapatır).
                      onPressed: () => GoRouter.of(context)
                        ..go(AppRoutes.orders)
                        ..push(AppRoutes.order(o.id)),
                    ),
                    const SizedBox(height: 8),
                    AppButton.text(
                      label: 'Keşfete dön',
                      size: AppButtonSize.large,
                      onPressed: () => context.go(AppRoutes.discover),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
