import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_order_widgets.dart';
import '../widgets/merchant_widgets.dart';

/// E6.a · Sipariş detayı (esnaf): müşteri, ürün, saatler, tutar kırılımı, emanet durumu; Teslim et / Müşteriyi puanla.
class E6aSiparisDetayScreen extends ConsumerWidget {
  const E6aSiparisDetayScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(merchantOrderProvider(orderId));
    final o = value.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(o == null ? 'Sipariş' : 'Sipariş #${o.order.publicCode}'),
        actions: [
          if (o != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: AppBadge.orderStatus(o.status, o.order.status.merchantLabel ?? o.order.status.label),
              ),
            ),
        ],
      ),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(merchantOrderProvider(orderId)),
        loading: const Padding(
          padding: EdgeInsets.all(AppSpacing.page),
          child: SkeletonList(count: 3, itemHeight: 110),
        ),
        data: (o) => _Body(order: o),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.order});
  final MerchantOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = order;
    final ord = o.order;
    final l = ord.listing;
    final window = orderWindow(o);
    final container = ord.bringsContainer
        ? (ord.containerConfirmed == false ? 'Kabını getirmedi' : 'Kabını getirecek')
        : 'Kap yok';

    final (escrowText, escrowVariant, escrowIcon) = switch (ord.escrow.value) {
      'released' => ('Serbest bırakıldı', BadgeVariant.ok, Icons.lock_open_rounded),
      'refunded' => ('Müşteriye iade edildi', BadgeVariant.mute, Icons.undo_rounded),
      _ => ('Teslimde serbest bırakılacak', BadgeVariant.warn, Icons.lock_rounded),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 24),
      children: [
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  CustomerAvatar(o.initials),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.customerName, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                        const Text('Müşteri', style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ListingThumb(listing: l, width: 48, height: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l?.title ?? 'Sipariş', style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700)),
                        Text('${ord.quantity} adet · $container', style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            children: [
              if (window != null) KvRow('Teslim aralığı', window),
              KvRow('Check-in', ord.checkedInAt != null ? Fmt.time(ord.checkedInAt!) : (o.isCheckedIn ? 'Var' : '—')),
              if (ord.deliveredAt != null) KvRow('Teslim', Fmt.time(ord.deliveredAt!)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KvRow('Brüt', Fmt.money(ord.total)),
              KvRow('Komisyon (${Fmt.percent(ord.commissionRate)})', '−${Fmt.money(ord.commissionAmount)}'),
              KvRow('Net', Fmt.money(ord.merchantNet), total: true),
              const SizedBox(height: 8),
              AppBadge(escrowText, variant: escrowVariant, icon: escrowIcon, big: true),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (o.status == 'disputed')
          const NoteBox(
            icon: Icons.gavel_rounded,
            text: 'Müşteri dükkânda olduğunu bildirdi, teslim onaylanmadı. İnceleniyor.',
          )
        else if (o.merchantWarned)
          const NoteBox(variant: NoteVariant.warn, text: 'İade edildi · uyarı aldın')
        else if (o.isPending)
          AppButton(
            label: 'Teslim et',
            icon: Icons.qr_code_scanner_rounded,
            onPressed: () => goDeliver(context, ref, o),
          )
        else if (o.isRateable)
          AppButton(
            label: 'Müşteriyi puanla',
            icon: Icons.star_rounded,
            onPressed: () => context.push(AppRoutes.merchantRateCustomer(o.id)),
          )
        else if (o.rating != null)
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Text('Verdiğin puan', style: AppTextStyles.small.copyWith(color: AppColors.mute)),
                const Spacer(),
                StarPicker(value: o.rating!.score, size: 20),
              ],
            ),
          ),
      ],
    );
  }
}
