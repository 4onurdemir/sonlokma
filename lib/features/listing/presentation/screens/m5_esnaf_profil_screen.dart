import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/auth_redirect.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/launch.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../discover/presentation/widgets/listing_card.dart';
import '../../../orders/presentation/widgets/report_form.dart';
import '../../../orders/presentation/widgets/ui_bits.dart';
import '../../providers/listing_providers.dart';

final _dots = DateFormat('dd.MM.yyyy');

/// M5 Esnaf profili: kapak + kimlik, sayılar, şubeler (Ara / yol tarifi), Aktif ilanlar | Geçmişte sattıkları,
/// değerlendirmeler, satıcı bilgileri. ⋯ → Esnafı raporla.
class M5EsnafProfilScreen extends ConsumerStatefulWidget {
  const M5EsnafProfilScreen({super.key, required this.businessId});
  final String businessId;

  @override
  ConsumerState<M5EsnafProfilScreen> createState() => _M5EsnafProfilScreenState();
}

class _M5EsnafProfilScreenState extends ConsumerState<M5EsnafProfilScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(businessProfileProvider(widget.businessId));
    // Veri gelince geri okunu kapak çizer; yüklenirken ve hatada burada.
    if (value is AsyncLoading || value.hasError) {
      return Scaffold(
        body: Stack(
          children: [
            AsyncView(
              value: value,
              onRetry: () => ref.invalidate(businessProfileProvider(widget.businessId)),
              loading: ListView(
                padding: EdgeInsets.zero,
                children: const [
                  Skeleton(height: 150, radius: 0),
                  SizedBox(height: 300, child: SkeletonList(count: 3, itemHeight: 80)),
                ],
              ),
              data: (_) => const SizedBox.shrink(),
            ),
            Positioned(
              left: 12,
              top: MediaQuery.paddingOf(context).top + 8,
              child: OverlayIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Geri',
                onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.discover),
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(businessProfileProvider(widget.businessId)),
        data: (p) => CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: 190,
                child: Stack(
                  children: [
                    Positioned(top: 0, left: 0, right: 0, height: 150, child: _Cover(profile: p)),
                    Positioned(
                      left: AppSpacing.page,
                      right: AppSpacing.page,
                      bottom: 0,
                      child: _LogoRow(profile: p),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 12),
              sliver: SliverToBoxAdapter(child: _Identity(profile: p)),
            ),
            SliverToBoxAdapter(
              child: _Tabs(index: _tab, activeCount: p.activeListingCount, onTap: (i) => setState(() => _tab = i)),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 10)),
            if (_tab == 0) _ActiveListings(profile: p) else SliverToBoxAdapter(child: _PastSales(businessId: p.id)),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                16,
                AppSpacing.page,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverToBoxAdapter(child: _ProfileFooter(profile: p)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Değerlendirmeler + satıcı bilgileri.
class _ProfileFooter extends StatelessWidget {
  const _ProfileFooter({required this.profile});
  final BusinessProfile profile;

  @override
  Widget build(BuildContext context) {
    final seller = profile.seller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Reviews(profile: profile),
        if (seller != null) ...[
          const SizedBox(height: 12),
          AccordionCard(
            icon: Icons.gavel_rounded,
            title: 'Satıcı bilgileri',
            child: Column(
              children: [
                KvRow('Unvan', seller.legalName ?? '—'),
                KvRow('VKN', seller.vkn ?? '—'),
                KvRow('Vergi dairesi', seller.taxOffice ?? '—'),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.profile});
  final BusinessProfile profile;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final first = profile.activeListings.firstOrNull;
    final fallback = first != null
        ? Opacity(opacity: .85, child: ListingPhoto(listing: first, emojiSize: 64))
        : Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppPalette.light.accentSoft, AppPalette.light.accent, AppPalette.light.secondary],
              ),
            ),
            child: const Icon(Icons.storefront_rounded, size: 56, color: Colors.white),
          );
    final cover = profile.business.coverUrl;
    return SizedBox(
      height: 150,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (cover == null || cover.isEmpty)
            fallback
          else
            CachedNetworkImage(
              imageUrl: cover,
              memCacheWidth: (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round(),
              fit: BoxFit.cover,
              placeholder: (_, _) => fallback,
              errorWidget: (_, _, _) => fallback,
            ),
          Positioned(
            left: 12,
            top: top + 8,
            child: OverlayIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Geri',
              onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.discover),
            ),
          ),
          Positioned(
            right: 12,
            top: top + 8,
            child: PopupMenuButton<String>(
              tooltip: 'Diğer',
              onSelected: (_) {
                if (!requireLogin(context, returnTo: AppRoutes.business(profile.id))) return;
                showReportSheet(context, targetType: 'business', targetId: profile.id, subtitle: profile.name);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(Icons.flag_outlined, size: 20, color: AppColors.heading),
                      const SizedBox(width: 10),
                      const Text('Esnafı raporla'),
                    ],
                  ),
                ),
              ],
              child: IgnorePointer(
                child: OverlayIconButton(icon: Icons.more_vert_rounded, tooltip: 'Diğer', onPressed: () {}),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({required this.profile});
  final BusinessProfile profile;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final r = p.business.rating;
    final category = p.primaryCategory?.name.split('/').first.trim();
    final sub = [?category, ?p.district].join(' · ');
    final stats = p.stats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: AppTextStyles.h1.copyWith(fontSize: 26)),
                  if (sub.isNotEmpty) Text(sub, style: AppTextStyles.bodyMute.copyWith(fontSize: 13)),
                ],
              ),
            ),
            if (r != null && r.count > 0)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '★ ${Fmt.rating(r.average)}',
                    style: AppTextStyles.priceNew.copyWith(fontSize: 26, color: AppColors.secondary),
                  ),
                  Text('${r.count} değerlendirme', style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w700)),
                ],
              )
            else
              Text('Henüz değerlendirme yok', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
        if (p.business.description != null && p.business.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(p.business.description!.trim(), style: AppTextStyles.small),
        ],
        if (!p.isServing) ...[
          const SizedBox(height: 12),
          const NoteBox(variant: NoteVariant.warn, text: 'Bu işletme şu an hizmet vermiyor.'),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Stat(value: Fmt.kg(stats.savedKg), label: 'Kurtarılan yemek'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Stat(value: '${stats.totalSold}', label: 'Toplam satış'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Stat(
                value: stats.cheapestSale == null ? '—' : Fmt.money(stats.cheapestSale!),
                label: 'En ucuz satış',
              ),
            ),
          ],
        ),
        for (final b in p.branches) ...[const SizedBox(height: 12), _BranchCard(branch: b)],
      ],
    );
  }
}

/// Kapakla örtüşen logo + "Onaylı işletme" satırı.
class _LogoRow extends StatelessWidget {
  const _LogoRow({required this.profile});
  final BusinessProfile profile;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        BusinessLogo(name: profile.name, url: profile.business.logoUrl, size: 76, borderColor: AppColors.background),
        const Spacer(),
        if (profile.isVerified)
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: AppBadge('Onaylı işletme', variant: BadgeVariant.ok, icon: Icons.verified_rounded, big: true),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: AppTextStyles.priceNew.copyWith(fontSize: 18)),
          ),
          Text(label, style: AppTextStyles.tiny.copyWith(fontSize: 11.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({required this.branch});
  final ProfileBranch branch;

  @override
  Widget build(BuildContext context) {
    final b = branch.branch;
    final phone = b.phone?.trim();
    void directions() => openExternal(
      Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': '${b.lat},${b.lng}'}),
      mode: LaunchMode.externalApplication,
    );
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        children: [
          InkWell(
            onTap: directions,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.place_rounded, color: AppColors.heading),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [b.name, if (branch.distanceM != null) Fmt.distance(branch.distanceM)].join(' · '),
                        style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(b.address, style: AppTextStyles.caption),
                      if (b.workingHours != null && b.workingHours!.trim().isNotEmpty)
                        Text(b.workingHours!.trim(), style: AppTextStyles.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (phone != null && phone.isNotEmpty) ...[
                Icon(Icons.call_rounded, color: AppColors.heading),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    phone,
                    style: AppTextStyles.small.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                AppButton.outline(
                  label: 'Ara',
                  icon: Icons.call_rounded,
                  size: AppButtonSize.small,
                  expand: false,
                  onPressed: () => openExternal(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), ''))),
                ),
                const SizedBox(width: 8),
              ] else
                const Spacer(),
              Material(
                color: AppColors.accentSoft,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Yol tarifi al',
                  onPressed: directions,
                  icon: Icon(Icons.directions_rounded, color: AppColors.heading, size: 20),
                  constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.index, required this.activeCount, required this.onTap});
  final int index;
  final int activeCount;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          _TabItem(label: 'Aktif ilanlar', count: activeCount, on: index == 0, onTap: () => onTap(0)),
          _TabItem(label: 'Geçmişte sattıkları', on: index == 1, onTap: () => onTap(1)),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.label, this.count, required this.on, required this.onTap});
  final String label;
  final int? count;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(2, 13, 2, 11),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: on ? AppColors.heading : Colors.transparent, width: 3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: on ? AppColors.heading : AppColors.mute,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: on ? AppColors.heading : AppColors.muteSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 17 / 10.5,
                      fontWeight: FontWeight.w700,
                      color: on ? AppColors.onHeading : AppColors.mute,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveListings extends StatelessWidget {
  const _ActiveListings({required this.profile});
  final BusinessProfile profile;

  @override
  Widget build(BuildContext context) {
    final items = profile.activeListings;
    if (items.isEmpty) {
      return const SliverToBoxAdapter(
        child: EmptyState(compact: true, icon: Icons.storefront_outlined, title: 'Şu an aktif ilanı yok.'),
      );
    }
    return SliverPadding(
      padding: AppSpacing.pagePadding,
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          mainAxisExtent: kListingCardExtent,
        ),
        itemCount: items.length,
        itemBuilder: (context, i) => ListingCard(
          listing: items[i],
          showBusiness: false,
          onTap: () => context.push(AppRoutes.listing(items[i].id)),
        ),
      ),
    );
  }
}

class _PastSales extends ConsumerWidget {
  const _PastSales({required this.businessId});
  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: AppSpacing.pagePadding,
      child: AsyncView(
        value: ref.watch(pastSalesProvider(businessId)),
        onRetry: () => ref.invalidate(pastSalesProvider(businessId)),
        loading: const SizedBox(height: 190, child: SkeletonList(count: 2, itemHeight: 70)),
        data: (page) {
          if (page.items.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: EmptyState(compact: true, icon: Icons.history_rounded, title: 'Henüz satış yapılmadı.'),
            );
          }
          return Column(
            children: [
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < page.items.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _PastSaleRow(sale: page.items[i]),
                    ],
                  ],
                ),
              ),
              if (page.hasMore) _LoadMoreButton(onLoad: ref.read(pastSalesProvider(businessId).notifier).loadMore),
            ],
          );
        },
      ),
    );
  }
}

class _PastSaleRow extends StatelessWidget {
  const _PastSaleRow({required this.sale});
  final PastSale sale;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: AppColors.accentSoft,
      child: Icon(Icons.restaurant_rounded, color: AppColors.heading, size: 22),
    );
    final url = sale.photoUrl;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 44,
              height: 44,
              child: (url == null || url.isEmpty)
                  ? fallback
                  : CachedNetworkImage(
                      imageUrl: url,
                      memCacheWidth: (44 * MediaQuery.devicePixelRatioOf(context)).round(),
                      fit: BoxFit.cover,
                      placeholder: (_, _) => fallback,
                      errorWidget: (_, _, _) => fallback,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sale.title, style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700)),
                Text(
                  [Fmt.money(sale.price), if (sale.soldOn != null) _dots.format(sale.soldOn!)].join(' · '),
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          if (sale.foodRating != null && sale.foodRating!.count > 0) StarText(Fmt.rating(sale.foodRating!.average)),
        ],
      ),
    );
  }
}

class _Reviews extends StatelessWidget {
  const _Reviews({required this.profile});
  final BusinessProfile profile;

  @override
  Widget build(BuildContext context) {
    final count = profile.business.rating?.count ?? profile.recentReviews.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text('Değerlendirmeler', style: AppTextStyles.h3)),
            if (profile.recentReviews.isNotEmpty)
              InkWell(
                onTap: () => showAppSheet<void>(
                  context,
                  title: 'Değerlendirmeler',
                  child: _AllReviews(businessId: profile.id),
                ),
                child: Text('Tümü ($count)', style: AppTextStyles.link),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (profile.recentReviews.isEmpty)
          Text('Henüz değerlendirme yok', style: AppTextStyles.bodyMute)
        else
          for (final r in profile.recentReviews) ...[ReviewCard(review: r), const SizedBox(height: 10)],
      ],
    );
  }
}

class _AllReviews extends ConsumerWidget {
  const _AllReviews({required this.businessId});
  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncView(
      value: ref.watch(reviewsProvider(businessId)),
      onRetry: () => ref.invalidate(reviewsProvider(businessId)),
      loading: const SizedBox(height: 330, child: SkeletonList(count: 3, itemHeight: 90)),
      data: (page) => page.items.isEmpty
          ? Text('Henüz değerlendirme yok', style: AppTextStyles.bodyMute)
          : Column(
              children: [
                for (final r in page.items) ...[ReviewCard(review: r), const SizedBox(height: 10)],
                if (page.hasMore) _LoadMoreButton(onLoad: ref.read(reviewsProvider(businessId).notifier).loadMore),
              ],
            ),
    );
  }
}

/// Sayfalı listenin sonu: dokununca sonraki sayfa eklenir (istek sürerken düğme yükleniyor gösterir).
class _LoadMoreButton extends StatefulWidget {
  const _LoadMoreButton({required this.onLoad});
  final Future<void> Function() onLoad;

  @override
  State<_LoadMoreButton> createState() => _LoadMoreButtonState();
}

class _LoadMoreButtonState extends State<_LoadMoreButton> {
  bool _loading = false;

  Future<void> _load() async {
    setState(() => _loading = true);
    await widget.onLoad();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: 'Daha fazla göster',
      variant: AppButtonVariant.text,
      size: AppButtonSize.medium,
      loading: _loading,
      onPressed: _load,
    );
  }
}

/// Değerlendirme kartı (yemek ★ + esnaf ★).
class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});
  final Review review;

  @override
  Widget build(BuildContext context) {
    final r = review;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.accentSoft, shape: BoxShape.circle),
                child: Text(
                  r.authorInitials,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.heading),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.authorName, style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700)),
                    Text(_dots.format(r.createdAt.toLocal()), style: AppTextStyles.tiny),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _ScoreText(label: 'Yemek', score: r.foodScore),
                  _ScoreText(label: 'Esnaf', score: r.businessScore),
                ],
              ),
            ],
          ),
          if (r.comment != null && r.comment!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(r.comment!, style: AppTextStyles.small),
          ],
        ],
      ),
    );
  }
}

class _ScoreText extends StatelessWidget {
  const _ScoreText({required this.label, required this.score});
  final String label;
  final int? score;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: '$label ',
      children: [
        TextSpan(
          text: '★ ${score ?? '—'}',
          style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w800),
        ),
      ],
    ),
    style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w700),
  );
}
