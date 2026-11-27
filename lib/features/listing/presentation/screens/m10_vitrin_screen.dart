import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/stat_widgets.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/showcase_providers.dart';

/// M10 · Vitrin: haftalık / aylık / yıllık lider tablosu. Tasarım: mobil-ekranlar.html #m10.
class M10VitrinScreen extends ConsumerStatefulWidget {
  const M10VitrinScreen({super.key});

  @override
  ConsumerState<M10VitrinScreen> createState() => _M10VitrinScreenState();
}

class _M10VitrinScreenState extends ConsumerState<M10VitrinScreen> {
  ShowcasePeriod _period = ShowcasePeriod.week;

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(showcaseProvider(_period));
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TabHeader(title: 'Vitrin', subtitle: 'Müşterilerin en çok beğendiği esnaflar.'),
          _DarkTabs(value: _period, onChanged: (p) => setState(() => _period = p)),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(showcaseProvider(_period));
                try {
                  await ref.read(showcaseProvider(_period).future);
                } catch (_) {
                  // Hata durumu ekranda gösterilir.
                }
              },
              child: AsyncView<Showcase>(
                value: value,
                onRetry: () => ref.invalidate(showcaseProvider(_period)),
                loading: const _ShowcaseSkeleton(),
                data: (s) => s.entries.isEmpty ? const _Empty() : _Board(entries: s.entries, minRatings: s.minRatings),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tasarım .tabs.dk: koyu zeminde alt çizgili sekmeler.
class _DarkTabs extends StatelessWidget {
  const _DarkTabs({required this.value, required this.onChanged});
  final ShowcasePeriod value;
  final ValueChanged<ShowcasePeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      child: Row(
        children: [
          for (final p in ShowcasePeriod.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: p == value,
                child: InkWell(
                  onTap: () => p == value ? null : onChanged(p),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 13),
                    child: Column(
                      children: [
                        Text(
                          p.label,
                          style: TextStyle(
                            fontFamily: AppFonts.text,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: p == value ? Colors.white : Colors.white.withValues(alpha: .7),
                          ),
                        ),
                        const SizedBox(height: 11),
                        FractionallySizedBox(
                          widthFactor: .64,
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: p == value ? AppColors.accent : Colors.transparent,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.entries, required this.minRatings});
  final List<ShowcaseEntry> entries;
  final int minRatings;

  @override
  Widget build(BuildContext context) {
    final podium = entries.where((e) => e.rank <= 3).toList();
    final rest = entries.where((e) => e.rank > 3).toList();
    ShowcaseEntry? at(int rank) => podium.where((e) => e.rank == rank).firstOrNull;
    final first = at(1), second = at(2), third = at(3);

    // Satırlar tembel (SliverList); kart görünümü DecoratedSliver ile.
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 16, AppSpacing.page, 0),
          sliver: SliverToBoxAdapter(
            child: podium.isEmpty
                ? const SizedBox.shrink()
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(flex: 100, child: second == null ? const SizedBox() : _PodiumCard(entry: second)),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 112,
                        child: first == null ? const SizedBox() : _PodiumCard(entry: first, top: true),
                      ),
                      const SizedBox(width: 8),
                      Expanded(flex: 100, child: third == null ? const SizedBox() : _PodiumCard(entry: third)),
                    ],
                  ),
          ),
        ),
        if (rest.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 0),
            sliver: DecoratedSliver(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              sliver: SliverList.separated(
                itemCount: rest.length,
                itemBuilder: (_, i) => _Row(entry: rest[i]),
                separatorBuilder: (_, _) => const Divider(height: 1),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 24),
          sliver: SliverToBoxAdapter(
            child: Text(
              'Sıralama, dönem içindeki esnaf puanlarının ortalamasına göre yapılır. '
              'Listeye girmek için en az $minRatings değerlendirme gerekir.',
              style: AppTextStyles.tiny,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({required this.entry, this.top = false});
  final ShowcaseEntry entry;
  final bool top;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: top ? AppColors.secondarySoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: top ? AppColors.secondary : AppColors.line, width: top ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.business(entry.id)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(6, top ? 14 : 12, 6, top ? 16 : 12),
          child: Column(
            children: [
              top
                  ? AppBadge('${entry.rank}', icon: Icons.emoji_events_rounded)
                  : AppBadge('${entry.rank}', variant: BadgeVariant.mute),
              const SizedBox(height: 4),
              BusinessLogo(name: entry.displayName, url: entry.logoUrl, size: top ? 60 : 48),
              const SizedBox(height: 4),
              Text(
                entry.displayName,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: top ? 13 : 12,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '★ ${Fmt.rating(entry.rating.average)}',
                style: TextStyle(fontSize: top ? 15 : 13, fontWeight: FontWeight.w800, color: AppColors.secondary),
              ),
              const SizedBox(height: 4),
              Text('${entry.rating.count} değ.', style: AppTextStyles.tiny),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});
  final ShowcaseEntry entry;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push(AppRoutes.business(entry.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              child: Text(
                '${entry.rank}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.mute,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 12),
            BusinessLogo(name: entry.displayName, url: entry.logoUrl, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                  if (entry.district != null) Text(entry.district!, style: AppTextStyles.caption),
                ],
              ),
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '★ ${Fmt.rating(entry.rating.average)}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.secondary),
                  ),
                  TextSpan(
                    text: ' · ${entry.rating.count}',
                    style: const TextStyle(color: AppColors.mute),
                  ),
                ],
              ),
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        SizedBox(height: 40),
        EmptyState(
          icon: Icons.emoji_events_outlined,
          title: 'Bu dönemde listeye girecek kadar değerlendirme yok.',
          compact: true,
        ),
      ],
    );
  }
}

class _ShowcaseSkeleton extends StatelessWidget {
  const _ShowcaseSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 16, AppSpacing.page, 16),
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Skeleton(height: 150, radius: AppRadius.card)),
            SizedBox(width: 8),
            Expanded(child: Skeleton(height: 172, radius: AppRadius.card)),
            SizedBox(width: 8),
            Expanded(child: Skeleton(height: 150, radius: AppRadius.card)),
          ],
        ),
        for (var i = 0; i < 4; i++) ...[const SizedBox(height: 10), const Skeleton(height: 56, radius: AppRadius.card)],
      ],
    );
  }
}
