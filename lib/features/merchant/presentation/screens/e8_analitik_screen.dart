import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/stat_widgets.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_analytics_providers.dart';

/// E8 · Esnaf analitiği: 2×3 sayı kartı + satış çubuk grafiği. Tasarım: mobil-ekranlar.html #e8.
class E8AnalitikScreen extends ConsumerStatefulWidget {
  const E8AnalitikScreen({super.key});

  @override
  ConsumerState<E8AnalitikScreen> createState() => _E8AnalitikScreenState();
}

class _E8AnalitikScreenState extends ConsumerState<E8AnalitikScreen> {
  MerchantPeriod _period = MerchantPeriod.week;

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(merchantAnalyticsProvider(_period));
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabHeader(
            title: 'Analitik',
            bottom: AppSegmented<MerchantPeriod>(
              dark: true,
              options: [for (final p in MerchantPeriod.values) (p, p.label)],
              value: _period,
              onChanged: (p) => setState(() => _period = p),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(merchantAnalyticsProvider(_period));
                try {
                  await ref.read(merchantAnalyticsProvider(_period).future);
                } catch (_) {
                  // Hata ekranda gösterilir.
                }
              },
              child: AsyncView<MerchantAnalytics>(
                value: value,
                onRetry: () => ref.invalidate(merchantAnalyticsProvider(_period)),
                loading: const _Skeleton(),
                data: (a) => a.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 40),
                          EmptyState(icon: Icons.bar_chart_rounded, title: 'Bu dönemde satış yok.', compact: true),
                        ],
                      )
                    : _Body(data: a, period: _period),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.data, required this.period});
  final MerchantAnalytics data;
  final MerchantPeriod period;

  static const _days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  static const _months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

  String get _chartTitle => switch (period) {
    MerchantPeriod.week => 'Günlere göre satış',
    MerchantPeriod.month => 'Haftalara göre satış',
    MerchantPeriod.year => 'Aylara göre satış',
  };

  /// Sunucu yalnız satış olan günleri döndürür; döneme göre gruplayıp boşları 0 ile doldur.
  List<BarDatum> _bars() {
    final now = DateTime.now();
    switch (period) {
      case MerchantPeriod.week:
        final q = List.filled(7, 0);
        for (final d in data.daily) {
          q[d.date.weekday - 1] += d.quantity;
        }
        return [for (var i = 0; i < 7; i++) BarDatum(_days[i], q[i])];
      case MerchantPeriod.month:
        final weeks = ((DateTime(now.year, now.month + 1, 0).day) / 7).ceil();
        final q = List.filled(weeks, 0);
        for (final d in data.daily) {
          final i = ((d.date.day - 1) ~/ 7).clamp(0, weeks - 1);
          q[i] += d.quantity;
        }
        return [for (var i = 0; i < weeks; i++) BarDatum('${i + 1}. hf', q[i])];
      case MerchantPeriod.year:
        final q = List.filled(now.month, 0);
        for (final d in data.daily) {
          if (d.date.year == now.year && d.date.month <= now.month) q[d.date.month - 1] += d.quantity;
        }
        return [for (var i = 0; i < now.month; i++) BarDatum(_months[i], q[i])];
    }
  }

  @override
  Widget build(BuildContext context) {
    final bars = _bars();
    var hi = 0;
    for (var i = 1; i < bars.length; i++) {
      if (bars[i].value > bars[hi].value) hi = i;
    }
    final rating = data.rating;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 24),
      children: [
        StatGrid(
          children: [
            StatTile(label: 'Satış adedi', value: '${data.salesCount}'),
            StatTile(label: 'Kazanç (net)', value: Fmt.money(data.net), note: 'Brüt ${Fmt.money(data.gross)}'),
            StatTile(
              label: data.commissionPercent == null
                  ? 'Ödenen komisyon'
                  : 'Ödenen komisyon (%${data.commissionPercent})',
              value: Fmt.money(data.commission),
            ),
            StatTile(label: 'Kurtarılan', value: Fmt.kg(data.savedKg), highlight: true),
            StatTile(
              label: 'Ortalama puan',
              value: rating == null || rating.count == 0 ? '—' : '★ ${Fmt.rating(rating.average)}',
              note: '${rating?.count ?? 0} değerlendirme',
            ),
            StatTile(
              label: 'En çok satan',
              value: data.topProductTitle ?? '—',
              valueSize: 15,
              note: data.topProductTitle == null ? null : '${data.topProductQuantity} adet',
            ),
          ],
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: _chartTitle, trailing: 'adet'),
              const SizedBox(height: 8),
              SimpleBarChart(data: bars, height: 96 + 38, highlightIndex: hi),
            ],
          ),
        ),
        const SizedBox(height: 10),
        AppListCard(
          children: [
            AppListTile(
              leading: Icons.schedule_rounded,
              title: data.busiestHour == null ? 'En yoğun: —' : 'En yoğun: ${data.busiestHour}',
              showChevron: false,
            ),
            AppListTile(
              leading: Icons.person_off_outlined,
              title: 'Gelmeyen: ${data.noShowCount} sipariş (%${data.noShowRate})',
              showChevron: false,
            ),
          ],
        ),
        const SizedBox(height: 10),
        const NoteBox(text: 'Kurtarılan kg, ürün kategorisine göre tahmini ağırlıktır.'),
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
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 12),
      children: const [
        _SkeletonPair(),
        SizedBox(height: 10),
        _SkeletonPair(),
        SizedBox(height: 10),
        _SkeletonPair(),
        SizedBox(height: 10),
        Skeleton(height: 160, radius: AppRadius.card),
      ],
    );
  }
}

class _SkeletonPair extends StatelessWidget {
  const _SkeletonPair();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Skeleton(height: 72, radius: 14)),
        SizedBox(width: 10),
        Expanded(child: Skeleton(height: 72, radius: 14)),
      ],
    );
  }
}
