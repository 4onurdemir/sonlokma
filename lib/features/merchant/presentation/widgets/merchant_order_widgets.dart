import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';
import 'merchant_widgets.dart';

/// "20:09'da", "20:00'de", "20:15'te" (Türkçe bulunma eki saatin son okunan sayısına göre).
String locativeTime(DateTime t) {
  final l = t.toLocal();
  final text = Fmt.time(l);
  final n = l.minute != 0 ? l.minute : l.hour;
  String suffix;
  if (n == 0) {
    suffix = 'da';
  } else if (n % 10 != 0) {
    suffix = switch (n % 10) {
      3 || 4 || 5 => 'te',
      6 || 9 => 'da',
      _ => 'de',
    };
  } else {
    suffix = switch (n ~/ 10 % 10) {
      1 || 3 => 'da',
      4 => 'ta',
      _ => 'de', // 20 yirmi, 50 elli
    };
  }
  return "$text'$suffix";
}

/// "Teslim et" (E3/E6/E6.a) → E5 kod girişi bu sipariş seçili.
void goDeliver(BuildContext context, WidgetRef ref, MerchantOrder order) {
  ref.read(deliverPreselectProvider.notifier).set(order);
  context.go(AppRoutes.merchantDeliver);
}

String orderLine(MerchantOrder o) {
  final title = o.order.listing?.title ?? 'Sipariş';
  return '$title ×${o.order.quantity}';
}

String? orderWindow(MerchantOrder o) {
  final s = o.start, e = o.end;
  if (s == null || e == null) return null;
  return Fmt.timeRange(s, e);
}

/// Sipariş satırı (.li): E3 bekleyen teslimler ve E6 listeleri.
class MerchantOrderRow extends ConsumerWidget {
  const MerchantOrderRow({super.key, required this.order, this.compact = false});
  final MerchantOrder order;

  /// E3: tek satır "Elif Y. · Yaş pasta ×1".
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = order;
    final window = orderWindow(o);
    final checkedIn = o.isPending && o.isCheckedIn;

    final badges = <Widget>[
      if (checkedIn)
        AppBadge(
          o.order.checkedInAt != null && !compact ? 'Dükkânda · ${Fmt.time(o.order.checkedInAt!)}' : 'Dükkânda',
          variant: BadgeVariant.okFilled,
          icon: Icons.where_to_vote_rounded,
        ),
      if (o.isPending && o.order.bringsContainer)
        const AppBadge('Kabını getirecek', variant: BadgeVariant.accent, icon: Icons.recycling_rounded),
    ];

    final lines = <Widget>[
      if (compact)
        Text('${o.customerName} · ${orderLine(o)}', style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700))
      else ...[
        Text(o.customerName, style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700)),
        Text('${orderLine(o)} · ${Fmt.money(o.order.total)}', style: AppTextStyles.caption),
      ],
      ...switch (o.status) {
        'delivered' => [
          Text(
            [
              if (o.order.deliveredAt != null) 'Teslim ${Fmt.time(o.order.deliveredAt!)}',
              'Net ${Fmt.money(o.order.merchantNet)}',
            ].join(' · '),
            style: AppTextStyles.caption,
          ),
        ],
        'no_show' => [const Text('Gelmedi · ödeme sana aktarıldı', style: AppTextStyles.caption)],
        'disputed' => [
          const Text(
            'Müşteri dükkânda olduğunu bildirdi, teslim onaylanmadı. İnceleniyor.',
            style: AppTextStyles.caption,
          ),
        ],
        'refunded' when o.merchantWarned => [const Text('İade edildi · uyarı aldın', style: AppTextStyles.caption)],
        _ => [if (window != null) Text(window, style: AppTextStyles.caption)],
      },
      if (badges.isNotEmpty) ...[const SizedBox(height: 4), Wrap(spacing: 6, runSpacing: 4, children: badges)],
    ];

    Widget? trailing;
    if (o.isPending) {
      trailing = AppButton(
        label: 'Teslim et',
        size: AppButtonSize.small,
        expand: false,
        variant: checkedIn ? AppButtonVariant.primary : AppButtonVariant.tonal,
        onPressed: () => goDeliver(context, ref, o),
      );
    } else if (o.rating != null) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 18, color: AppColors.secondary),
          const SizedBox(width: 2),
          Text('${o.rating!.score}', style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w800)),
        ],
      );
    } else if (o.isRateable) {
      trailing = AppButton(
        label: 'Puanla',
        size: AppButtonSize.small,
        expand: false,
        variant: AppButtonVariant.tonal,
        onPressed: () => context.push(AppRoutes.merchantRateCustomer(o.id)),
      );
    }

    return Material(
      color: checkedIn && !compact ? AppColors.okSoft : AppColors.surface,
      child: InkWell(
        onTap: () => context.push(AppRoutes.merchantOrder(o.id)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              CustomerAvatar(
                o.initials,
                size: 36,
                background: checkedIn && !compact ? AppColors.surface : AppColors.accentSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing],
            ],
          ),
        ),
      ),
    );
  }
}

/// Sipariş özet kartı (E5.a, E5 ön seçim, E7): ürün görseli, ad, tip, büyük adet.
class OrderProductCard extends StatelessWidget {
  const OrderProductCard({super.key, required this.order});
  final MerchantOrder order;

  @override
  Widget build(BuildContext context) {
    final l = order.order.listing;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ListingThumb(listing: l, width: 64, height: 64, radius: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l?.title ?? 'Sipariş', style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700)),
                if (l != null) Text(l.type.label, style: AppTextStyles.caption),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                '${order.order.quantity}',
                style: AppTextStyles.display.copyWith(fontSize: 40, height: 1, color: AppColors.primary),
              ),
              Text('ADET', style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }
}
