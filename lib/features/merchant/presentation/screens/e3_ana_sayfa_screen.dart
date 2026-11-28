import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/domain.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../discover/providers/discover_providers.dart' show businessRulesProvider;
import '../../../guide/guide_controller.dart';
import '../../../guide/guide_keys.dart';
import '../../../guide/presentation/coach_trigger.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_order_widgets.dart';
import '../widgets/merchant_widgets.dart';

/// E3 · Esnaf ana sayfa: bugünkü kazanç, bekleyen teslimler, bugünkü ilanlar, "+ İlan oluştur".
class E3AnaSayfaScreen extends ConsumerWidget {
  const E3AnaSayfaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(merchantSummaryProvider);
    final sessionName = ref.watch(sessionProvider.select((s) => s?.business?.displayName)) ?? '';
    final summary = value.value;
    final name = summary?.business?.displayName ?? sessionName;
    final logoUrl = summary?.business?.logoUrl ?? ref.watch(sessionProvider.select((s) => s?.business?.logoUrl));
    final branch =
        summary?.business?.branches.firstOrNull?.name ??
        summary?.todayListings.map((l) => l.branch?.name).whereType<String>().firstOrNull;
    final date = DateFormat('d MMMM EEEE', 'tr_TR').format(summary?.date ?? DateTime.now());

    return CoachTrigger(
      role: GuideRole.merchant,
      location: AppRoutes.merchantHome,
      child: Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          key: GuideKeys.createListing,
          heroTag: 'e3-fab',
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          onPressed: () => context.push(AppRoutes.merchantListingNew),
          icon: const Icon(Icons.add_rounded),
          label: const Text('İlan oluştur', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ),
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
          child: RefreshIndicator(
            onRefresh: () async {
              refreshMerchantData(ref);
              await ref.read(merchantSummaryProvider.future);
            },
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _Header(name: name, subtitle: [date, ?branch].join(' · '), logoUrl: logoUrl),
                AsyncView(
                  value: value,
                  onRetry: () => ref.invalidate(merchantSummaryProvider),
                  loading: const _Loading(),
                  data: (s) => _Body(summary: s),
                ),
                const SizedBox(height: 96),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.subtitle, this.logoUrl});
  final String name;
  final String subtitle;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    final white78 = TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: .78));
    return Container(
      color: AppColors.primary,
      padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 6, 18, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Merhaba,', style: white78),
                Text(name, style: AppTextStyles.tabHead, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(subtitle, style: white78),
              ],
            ),
          ),
          // İşletmem sekmesine kısayol (44x44'ten büyük dokunma alanı).
          Semantics(
            button: true,
            label: 'İşletmem',
            child: InkWell(
              key: const Key('e3-avatar'),
              customBorder: const CircleBorder(),
              onTap: () => context.go(AppRoutes.merchantBusiness),
              child: BusinessLogo(name: name, url: logoUrl, border: true),
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.page),
      child: Column(children: [Skeleton(height: 150, radius: 16), SizedBox(height: 16), SkeletonRows(count: 3)]),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.summary});
  final MerchantSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = summary;
    // Özetteki "Satılan" bekleyen siparişleri de sayar (committed); kartlar da aynı sayıyı göstersin.
    // Sayı özet satırından gelir (`todaySold`). Alanları göndermeyen eski sunucuda ilanlarım ile eşlenir; o liste
    // tükenen ilanı içermez (yalnız 'active'), bu yüzden tek başına yetmez.
    final sold = ref.watch(
      merchantListingsProvider('active').select(
        (v) => {for (final m in v.value?.items ?? const <MerchantListing>[]) m.id: (m.committedQuantity, m.totalStock)},
      ),
    );
    // Satış varsa gerçekleşen oran; yoksa sunucu ayarı (yüklenmediyse yüzde gösterilmez).
    final rate = s.gross > 0
        ? (s.commission / s.gross * 100).round()
        : ref.watch(businessRulesProvider.select((v) => v.value?.commissionRate.round()));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Kahve zeminden taşan özet kartı.
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.primary, AppColors.primary, AppColors.background, AppColors.background],
              stops: [0, .35, .35, 1],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 0),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.line),
              boxShadow: [
                BoxShadow(
                  color: AppPalette.light.ink.withValues(alpha: .35),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                  spreadRadius: -10,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BUGÜNKÜ KAZANÇ (NET)', style: AppTextStyles.overline),
                Text(Fmt.money(s.net), style: AppTextStyles.priceNew.copyWith(fontSize: 30)),
                Text(
                  'Brüt ${Fmt.money(s.gross)} · Komisyon${rate == null ? '' : ' (%$rate)'} ${Fmt.money(s.commission)}',
                  style: AppTextStyles.tiny,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        value: '${s.pendingCount}',
                        label: 'Bekleyen teslim',
                        bg: AppColors.warnSoft,
                        fg: AppColors.warnInk,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        value: '${s.soldCount} / ${s.totalCount}',
                        label: 'Satılan',
                        bg: AppColors.muteSoft,
                        fg: AppColors.heading,
                        labelColor: AppColors.mute,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 16, AppSpacing.page, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                'Bekleyen teslimler',
                action: 'Tümü (${s.pendingCount})',
                onAction: () => context.go(AppRoutes.merchantOrders),
              ),
              const SizedBox(height: 8),
              if (s.pendingOrders.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Text('Bekleyen teslim yok.', style: AppTextStyles.bodyMute, textAlign: TextAlign.center),
                )
              else
                ListBox(children: [for (final o in s.pendingOrders) MerchantOrderRow(order: o, compact: true)]),
              const SizedBox(height: 16),
              SectionHeader(
                'Bugünkü ilanlar',
                action: 'Tüm ilanlarım',
                onAction: () => context.push(AppRoutes.merchantListings),
              ),
              const SizedBox(height: 8),
              if (s.todayListings.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'Bugün henüz ilan açmadın. Gün sonunda kalan ürünlerini ekle.',
                        style: AppTextStyles.bodyMute,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'İlan oluştur',
                        icon: Icons.add_rounded,
                        size: AppButtonSize.medium,
                        expand: false,
                        onPressed: () => context.push(AppRoutes.merchantListingNew),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: 140,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: s.todayListings.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => _TodayListingCard(
                      listing: s.todayListings[i],
                      sold: s.todaySold[s.todayListings[i].id] ?? sold[s.todayListings[i].id],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label, required this.bg, required this.fg, this.labelColor});
  final String value;
  final String label;
  final Color bg;
  final Color fg;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppTextStyles.priceNew.copyWith(fontSize: 20, color: fg)),
          Text(
            label,
            style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w700, color: labelColor ?? fg),
          ),
        ],
      ),
    );
  }
}

class _TodayListingCard extends StatelessWidget {
  const _TodayListingCard({required this.listing, this.sold});
  final Listing listing;

  /// (satılan = satılmış + teslim bekleyen, ilana konan toplam adet)
  final (int, int)? sold;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final (soldCount, total) = sold ?? (l.soldCount, l.stock + l.soldCount);
    return SizedBox(
      width: 150,
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: () => context.push(AppRoutes.merchantListingEdit(l.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListingThumb(
              listing: l,
              height: 64,
              radius: 0,
              iconSize: 30,
              overlay: Positioned(
                left: 8,
                top: 8,
                right: 8,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: FittedBox(child: ListingStatusBadge(l.status)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
                  ),
                  Text.rich(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    TextSpan(
                      children: [
                        TextSpan(
                          text: Fmt.money(l.price),
                          style: TextStyle(color: AppColors.heading, fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text: ' · $soldCount/$total satıldı',
                          style: TextStyle(color: AppColors.mute),
                        ),
                      ],
                    ),
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
