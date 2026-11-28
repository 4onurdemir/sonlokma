import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/models/domain.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/orders_providers.dart';
import '../widgets/order_bits.dart';
import '../widgets/tr_time.dart';

/// M7 Siparişlerim: Aktif | Geçmiş.
class M7SiparislerimScreen extends ConsumerStatefulWidget {
  const M7SiparislerimScreen({super.key});

  @override
  ConsumerState<M7SiparislerimScreen> createState() => _M7SiparislerimScreenState();
}

class _M7SiparislerimScreenState extends ConsumerState<M7SiparislerimScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Geri sayım ve "Teslim şimdi" geçişi için.
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(ordersTabProvider);
    final active = tab == 0;
    final activeCount = ref.watch(myOrdersProvider(true).select((v) => v.value?.total ?? 0));
    final value = ref.watch(myOrdersProvider(active));
    return Scaffold(
      body: Column(
        children: [
          const TabHeader(title: 'Siparişlerim'),
          _DarkTabs(
            index: tab,
            labels: const ['Aktif', 'Geçmiş'],
            counts: [activeCount, 0],
            onTap: ref.read(ordersTabProvider.notifier).set,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                invalidateOrders(ProviderScope.containerOf(context, listen: false));
                await ref.read(myOrdersProvider(active).future);
              },
              child: AsyncView(
                value: value,
                onRetry: () => ref.invalidate(myOrdersProvider(active)),
                loading: const SkeletonList(count: 3, itemHeight: 150),
                data: (page) => _OrderList(key: ValueKey(active), active: active, first: page),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Boş durum (çekip yenilenebilir).
class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: c.maxHeight,
          child: active
              ? EmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'Aktif siparişin yok.',
                  message: 'Yakınındaki esnafın gün sonu ilanlarına göz at, ilk siparişinle tasarruf sayacın başlasın.',
                  actions: [
                    AppButton(
                      label: 'Yemek keşfet',
                      icon: Icons.explore_rounded,
                      expand: false,
                      onPressed: () => context.go(AppRoutes.discover),
                    ),
                  ],
                )
              : const EmptyState(icon: Icons.receipt_long_rounded, title: 'Henüz siparişin yok.'),
        ),
      ),
    );
  }
}

/// Tembel liste + sayfalama: ilk sayfa provider'dan, sonrakiler sona yaklaşınca (aynı anda tek istek).
class _OrderList extends ConsumerStatefulWidget {
  const _OrderList({super.key, required this.active, required this.first});
  final bool active;
  final Paginated<CustomerOrder> first;

  @override
  ConsumerState<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends ConsumerState<_OrderList> {
  late List<CustomerOrder> _items = widget.first.items;
  late int _page = widget.first.currentPage;
  late bool _hasMore = widget.first.hasMore;
  bool _loading = false;

  @override
  void didUpdateWidget(covariant _OrderList old) {
    super.didUpdateWidget(old);
    if (!identical(old.first, widget.first)) {
      _items = widget.first.items;
      _page = widget.first.currentPage;
      _hasMore = widget.first.hasMore;
    }
  }

  Future<void> _more() async {
    if (_loading || !_hasMore) return;
    _loading = true;
    try {
      final next = await ref.read(ordersRepositoryProvider).myOrders(active: widget.active, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...next.items];
        _page = next.currentPage;
        _hasMore = next.hasMore;
      });
    } catch (_) {
      // Sonraki kaydırmada yeniden denenir.
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return _EmptyOrders(active: widget.active);
    final last = _items.length - 1;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 14, AppSpacing.page, 24),
      itemCount: _items.length,
      itemBuilder: (_, i) {
        if (i >= last - 3) _more();
        final o = _items[i];
        return widget.active
            ? Padding(
                padding: EdgeInsets.only(bottom: i == last ? 0 : 12),
                child: _ActiveOrderCard(order: o),
              )
            : _PastOrderRow(order: o, first: i == 0, last: i == last);
      },
    );
  }
}

/// Koyu sekmeler (`.tabs.dk`).
class _DarkTabs extends StatelessWidget {
  const _DarkTabs({required this.index, required this.labels, required this.counts, required this.onTap});
  final int index;
  final List<String> labels;
  final List<int> counts;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => onTap(i),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(2, 13, 2, 11),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: i == index ? AppColors.accent : Colors.transparent, width: 3),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: i == index ? Colors.white : Colors.white.withValues(alpha: .7),
                        ),
                      ),
                      if (counts[i] > 0) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: i == index ? AppColors.accent : Colors.white.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${counts[i]}',
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 17 / 10.5,
                              fontWeight: FontWeight.w700,
                              color: i == index ? AppColors.onAccent : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActiveOrderCard extends StatelessWidget {
  const _ActiveOrderCard({required this.order});
  final CustomerOrder order;

  @override
  Widget build(BuildContext context) {
    final o = order.order;
    final now = DateTime.now();
    final inWindow = order.isPaid && order.inWindow(now);
    final before = order.isPaid && now.isBefore(order.pickupStart);
    final business = o.business?.displayName;
    final branch = o.branch?.name;
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(AppRoutes.order(o.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OrderThumb(order: order),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.listing?.title ?? '#${o.publicCode}',
                      style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (business != null) Text([business, ?branch].join(' · '), style: AppTextStyles.caption),
                    Text(
                      '${o.quantity} adet · ${Fmt.money(o.total)}',
                      style: AppTextStyles.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              orderStatusBadge(order),
              if (o.bringsContainer && order.isPaid)
                const AppBadge('Kabını unutma!', variant: BadgeVariant.accent, icon: Icons.recycling_rounded),
            ],
          ),
          if (inWindow) ...[
            const SizedBox(height: 8),
            _TimeLine(
              icon: Icons.radio_button_checked_rounded,
              color: AppColors.ok,
              text: 'Teslim şimdi · ${TrTime.dative(order.pickupEnd)} kadar',
            ),
          ] else if (before) ...[
            const SizedBox(height: 8),
            _TimeLine(
              icon: Icons.schedule_rounded,
              color: AppColors.heading,
              text:
                  'Teslim ${TrTime.locative(order.pickupStart)} başlıyor · ${TrTime.duration(order.pickupStart.difference(now))}',
            ),
          ],
          if (order.isPaid && order.cancelDeadline != null) ...[
            const SizedBox(height: 4),
            Text(
              order.canCancel && now.isBefore(order.cancelDeadline!)
                  ? 'İptal için son: ${Fmt.time(order.cancelDeadline!)}'
                  : 'İptal süresi doldu (${Fmt.time(order.cancelDeadline!)}).',
              style: AppTextStyles.caption,
            ),
          ],
          if (inWindow) ...[
            const SizedBox(height: 8),
            AppButton(
              label: "QR'ı göster",
              icon: Icons.qr_code_2_rounded,
              size: AppButtonSize.medium,
              onPressed: () => context.push(AppRoutes.order(o.id)),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimeLine extends StatelessWidget {
  const _TimeLine({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ],
    );
  }
}

/// Geçmiş satırı (`.lst .li`): ilk/son satır kartın yuvarlak köşelerini taşır.
class _PastOrderRow extends StatelessWidget {
  const _PastOrderRow({required this.order, required this.first, required this.last});
  final CustomerOrder order;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final o = order.order;
    final date = o.deliveredAt ?? o.cancelledAt ?? order.pickupStart;
    Widget? trailing;
    if (order.canRate) {
      trailing = AppButton(
        label: 'Puanla',
        variant: AppButtonVariant.tonal,
        size: AppButtonSize.small,
        expand: false,
        onPressed: () => context.push(AppRoutes.rateOrder(o.id)),
      );
    } else if (order.isDelivered && order.rating?.foodScore != null) {
      trailing = Text(
        starString(order.rating!.foodScore!),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.secondary),
      );
    }
    final radius = BorderRadius.vertical(
      top: first ? const Radius.circular(AppRadius.card) : Radius.zero,
      bottom: last ? const Radius.circular(AppRadius.card) : Radius.zero,
    );
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: AppColors.line)),
        ),
        child: InkWell(
          onTap: () => context.push(AppRoutes.order(o.id)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                OrderThumb(order: order, size: 46, radius: AppRadius.sm),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.listing?.title ?? '#${o.publicCode}',
                        style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text('${kDateDots.format(date.toLocal())} · ${Fmt.money(o.total)}', style: AppTextStyles.caption),
                      const SizedBox(height: 4),
                      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: orderStatusBadge(order)),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
