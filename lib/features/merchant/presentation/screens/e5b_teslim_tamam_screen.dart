import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_widgets.dart';

/// E5.b · Teslim tamam: net tutar serbest bırakıldı; Müşteriyi puanla / Yeni teslim / Ana sayfa.
class E5bTeslimTamamScreen extends ConsumerWidget {
  const E5bTeslimTamamScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(merchantOrderProvider(orderId));
    return Scaffold(
      body: SafeArea(
        child: AsyncView(
          value: value,
          onRetry: () => ref.invalidate(merchantOrderProvider(orderId)),
          data: (o) => Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 48, AppSpacing.page, 24),
            child: Column(
              children: [
                Container(
                  width: 116,
                  height: 116,
                  decoration: const BoxDecoration(color: AppColors.okSoft, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(color: AppColors.ok, shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded, size: 46, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Teslim edildi!', style: AppTextStyles.h1, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ödeme hesabına aktarılmak üzere serbest bırakıldı:',
                        style: AppTextStyles.small.copyWith(color: AppColors.mute),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        child: Text(
                          Fmt.money(o.order.merchantNet),
                          style: AppTextStyles.priceNew.copyWith(fontSize: 38, color: AppColors.ok),
                        ),
                      ),
                      KvRow('Satış (brüt)', Fmt.money(o.order.total)),
                      KvRow(
                        'Komisyon (${Fmt.percent(o.order.commissionRate)})',
                        '−${Fmt.money(o.order.commissionAmount)}',
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (o.isRateable) ...[
                  AppButton(
                    label: 'Müşteriyi puanla',
                    icon: Icons.star_rounded,
                    onPressed: () => context.push(AppRoutes.merchantRateCustomer(o.id)),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: AppButton.outline(
                        label: 'Yeni teslim',
                        size: AppButtonSize.medium,
                        onPressed: () => context.go(AppRoutes.merchantDeliver),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton.outline(
                        label: 'Ana sayfa',
                        size: AppButtonSize.medium,
                        onPressed: () => context.go(AppRoutes.merchantHome),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
