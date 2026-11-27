import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/stat_widgets.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/profile_providers.dart';

/// M11.c · Analitiğim. Tasarım: mobil-ekranlar.html #m11c.
class M11cAnalitigimScreen extends ConsumerStatefulWidget {
  const M11cAnalitigimScreen({super.key});

  @override
  ConsumerState<M11cAnalitigimScreen> createState() => _M11cAnalitigimScreenState();
}

class _M11cAnalitigimScreenState extends ConsumerState<M11cAnalitigimScreen> {
  AnalyticsPeriod _period = AnalyticsPeriod.month;

  static const _periods = [AnalyticsPeriod.month, AnalyticsPeriod.threeMonths, AnalyticsPeriod.year];

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(myAnalyticsProvider(_period));
    return Scaffold(
      appBar: AppBar(title: const Text('Analitiğim')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 2, AppSpacing.page, 12),
            child: AppSegmented<AnalyticsPeriod>(
              options: [for (final p in _periods) (p, p.label)],
              value: _period,
              onChanged: (p) => setState(() => _period = p),
            ),
          ),
          Expanded(
            child: AsyncView<MyAnalytics>(
              value: value,
              onRetry: () => ref.invalidate(myAnalyticsProvider(_period)),
              loading: const _Skeleton(),
              data: (a) => a.totals.isEmpty
                  ? const EmptyState(
                      icon: Icons.insights_rounded,
                      title: 'Analitik için en az 1 teslim alınmış sipariş gerekli.',
                      compact: true,
                    )
                  : _Body(data: a, period: _period),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.data, required this.period});
  final MyAnalytics data;
  final AnalyticsPeriod period;

  static const _months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

  /// Sunucu yalnız siparişli ayları döndürür; dönemdeki boş ayları 0 ile doldur (en çok 12 çubuk).
  List<BarDatum> _bars() {
    final byMonth = {for (final m in data.monthly) m.month: m.savedAmount};
    final now = DateTime.now();
    final count = switch (period) {
      AnalyticsPeriod.month => 1,
      AnalyticsPeriod.threeMonths => 3,
      AnalyticsPeriod.year => now.month,
      AnalyticsPeriod.all => 12,
    };
    final shown = count < 6 && byMonth.length <= 6 ? 6 : count; // tasarımdaki gibi en az 6 ay göster
    return [
      for (var back = shown - 1; back >= 0; back--)
        () {
          final d = DateTime(now.year, now.month - back);
          final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
          final v = byMonth[key] ?? 0;
          return BarDatum(_months[d.month - 1], v, valueLabel: Fmt.money(v).replaceAll(' TL', ''));
        }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = data.totals;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 24),
      children: [
        StatGrid(
          children: [
            StatTile(label: 'Toplam sipariş', value: '${t.ordersCount}'),
            StatTile(label: 'Toplam harcama', value: Fmt.money(t.totalSpent)),
            StatTile(label: 'Tasarruf', value: Fmt.money(t.savedAmount), highlight: true),
            StatTile(label: 'Kurtarılan', value: '${Fmt.kg(t.savedKg)} · ${t.containers} kap'),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(title: 'Aylık tasarruf', trailing: 'TL'),
              const SizedBox(height: 8),
              SimpleBarChart(data: _bars()),
            ],
          ),
        ),
        if (data.topCategories.isNotEmpty) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(title: 'En çok aldığın kategoriler'),
                for (final c in data.topCategories.take(3)) ...[
                  const SizedBox(height: 8),
                  MeterRow(label: c.name, percent: c.percent),
                ],
              ],
            ),
          ),
        ],
        if (data.topBusinesses.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text('En çok gittiğin esnaflar', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          ),
          AppListCard(
            children: [
              for (final b in data.topBusinesses.take(3))
                InkWell(
                  onTap: () => context.push(AppRoutes.business(b.business.id)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(
                      children: [
                        BusinessLogo(name: b.business.displayName, url: b.business.logoUrl),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            b.business.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text('${b.count} sipariş', style: AppTextStyles.caption),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.chevron),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      children: const [
        Row(
          children: [
            Expanded(child: Skeleton(height: 66, radius: 14)),
            SizedBox(width: 10),
            Expanded(child: Skeleton(height: 66, radius: 14)),
          ],
        ),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: Skeleton(height: 66, radius: 14)),
            SizedBox(width: 10),
            Expanded(child: Skeleton(height: 66, radius: 14)),
          ],
        ),
        SizedBox(height: 12),
        Skeleton(height: 170, radius: AppRadius.card),
        SizedBox(height: 12),
        Skeleton(height: 140, radius: AppRadius.card),
      ],
    );
  }
}
