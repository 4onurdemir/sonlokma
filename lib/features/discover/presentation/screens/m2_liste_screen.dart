import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../guide/guide_keys.dart';
import '../../providers/discover_providers.dart';
import '../widgets/discover_sheets.dart';
import '../widgets/discover_top_bar.dart';
import '../widgets/listing_card.dart';

/// M2 · Keşfet · Liste: ortak üst çubuk, sonuç satırı, 2 sütunlu ilan ızgarası, sonsuz kaydırma.
class M2ListeScreen extends ConsumerStatefulWidget {
  const M2ListeScreen({super.key});

  @override
  ConsumerState<M2ListeScreen> createState() => _M2ListeScreenState();
}

class _M2ListeScreenState extends ConsumerState<M2ListeScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) {
        ref.read(discoverListProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(discoverListProvider);
    await ref
        .read(discoverListProvider.future)
        .catchError((_) => const ListingFeed(items: [], page: 1, lastPage: 1, total: 0));
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(discoverListProvider);
    final sort = ref.watch(discoverFiltersProvider.select((f) => f.sort));
    final hasLocation = ref.watch(discoverOriginProvider.select((a) => a.value != null));
    final sortName = sortLabel(!hasLocation && sort == 'distance' ? 'newest' : sort);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const DiscoverTopBar(view: DiscoverView.list),
          Expanded(
            child: AsyncView<ListingFeed>(
              value: feed,
              onRetry: () => ref.invalidate(discoverListProvider),
              loading: const SkeletonListingGrid(),
              data: (f) {
                if (f.items.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: LayoutBuilder(
                      builder: (context, c) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(height: c.maxHeight, child: const DiscoverEmptyList()),
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                        sliver: SliverToBoxAdapter(
                          child: Text(
                            '${f.total} ilan · $sortName',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.mute),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverGrid.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            mainAxisExtent: kListingCardExtent,
                          ),
                          itemCount: f.items.length,
                          itemBuilder: (context, i) => ListingCard(
                            key: i == 0 ? GuideKeys.listingCard : null,
                            listing: f.items[i],
                            onTap: () => context.push(AppRoutes.listing(f.items[i].id)),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            // Gösterge yalnız yükleme sürerken: bu sliver tembel değil, ekran dışındayken de
                            // animasyon çalışır ve liste boştayken sürekli kare üretir.
                            child: f.hasMore
                                ? SizedBox.square(
                                    dimension: 24,
                                    child: f.loadingMore ? const CircularProgressIndicator(strokeWidth: 2.5) : null,
                                  )
                                : Text('Hepsi bu kadar.', style: AppTextStyles.caption),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// M2 boş durum (haritada da aynı metin alt kartta).
class DiscoverEmptyList extends ConsumerWidget {
  const DiscoverEmptyList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasLocation = ref.watch(discoverOriginProvider.select((a) => a.value != null));
    return EmptyState(
      icon: Icons.search_off_rounded,
      title: 'Filtrelerine uyan ilan yok.',
      message:
          'Uzaklığı artırmayı ya da filtreleri temizlemeyi dene. Esnaflar ilanlarını genelde 18:00\'den sonra açıyor.',
      actions: [
        AppButton(label: 'Filtreleri temizle', onPressed: () => ref.read(discoverFiltersProvider.notifier).clear()),
        AppButton(
          label: 'Uzaklığı artır',
          variant: AppButtonVariant.outline,
          onPressed: hasLocation ? () => showFilterSheet(context, ref) : null,
        ),
      ],
    );
  }
}
