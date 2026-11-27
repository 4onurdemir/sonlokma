import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_order_widgets.dart';
import '../widgets/merchant_widgets.dart';

/// E6 · Siparişler: Bekleyen | Teslim edilen | Gelmeyen | İtirazlı + Bugün | Bu hafta | Tümü.
class E6SiparislerScreen extends ConsumerStatefulWidget {
  const E6SiparislerScreen({super.key});

  @override
  ConsumerState<E6SiparislerScreen> createState() => _E6SiparislerScreenState();
}

class _E6SiparislerScreenState extends ConsumerState<E6SiparislerScreen> {
  static const _tabs = [
    ('pending', 'Bekleyen', 'Bekleyen sipariş yok.'),
    ('delivered', 'Teslim edilen', 'Henüz teslim edilen sipariş yok.'),
    ('no_show', 'Gelmeyen', 'Gelmeyen müşteri yok.'),
    ('disputed', 'İtirazlı', 'İtiraz yok.'),
  ];
  static const _ranges = [('today', 'Bugün'), ('week', 'Bu hafta'), ('all', 'Tümü')];

  int _tab = 0;
  String _range = 'today';
  Map<String, int> _counts = const {};
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    // Bekleyen sekmesi açıkken 15 sn'de bir yenile (yeni sipariş ve check-in görünsün).
    _poll = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && _tab == 0) {
        ref.invalidate(merchantOrdersProvider(_query));
        ref.invalidate(pendingMerchantOrderCountProvider);
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  OrdersQuery get _query => (tab: _tabs[_tab].$1, range: _range);

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(merchantOrdersProvider(_query));
    final counts = value.value?.counts;
    if (counts != null && counts != _counts) _counts = counts;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TabHeader(title: 'Siparişler'),
          CountTabs(
            dark: true,
            scrollable: true,
            index: _tab,
            onTap: (i) => setState(() => _tab = i),
            tabs: [for (final t in _tabs) (t.$2, _counts.isEmpty ? null : _counts[t.$1] ?? 0)],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(merchantOrdersProvider(_query));
                ref.invalidate(pendingMerchantOrderCountProvider);
                await ref.read(merchantOrdersProvider(_query).future);
              },
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) =>
                    loadMoreOnScroll(n, () => ref.read(merchantOrdersProvider(_query).notifier).loadMore()),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 10),
                      sliver: SliverToBoxAdapter(
                        child: Wrap(
                          spacing: 8,
                          children: [
                            for (final (v, label) in _ranges)
                              AppChip(label: label, selected: _range == v, onTap: () => setState(() => _range = v)),
                          ],
                        ),
                      ),
                    ),
                    ...switch (value) {
                      AsyncData(:final value) when value.items.isEmpty => [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 40),
                            child: EmptyState(compact: true, icon: Icons.receipt_long_outlined, title: _tabs[_tab].$3),
                          ),
                        ),
                      ],
                      AsyncValue(:final value?) => [
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
                          sliver: SliverList.builder(
                            itemCount: value.items.length,
                            itemBuilder: (_, i) => BoxedListItem(
                              first: i == 0,
                              last: i == value.items.length - 1,
                              child: MerchantOrderRow(order: value.items[i]),
                            ),
                          ),
                        ),
                        if (value.loadingMore)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          ),
                      ],
                      AsyncError(:final error) => [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: ErrorState(
                            error: error,
                            onRetry: () => ref.invalidate(merchantOrdersProvider(_query)),
                          ),
                        ),
                      ],
                      _ => [
                        const SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
                          sliver: SliverToBoxAdapter(child: SkeletonRows()),
                        ),
                      ],
                    },
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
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
