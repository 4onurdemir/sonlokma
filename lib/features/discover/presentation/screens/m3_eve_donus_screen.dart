import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/models/domain.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../profile/providers/profile_providers.dart';
import '../../providers/discover_providers.dart';
import '../widgets/discover_sheets.dart';
import '../widgets/discover_top_bar.dart';
import '../widgets/listing_card.dart';
import '../widgets/map_widgets.dart';
import '../widgets/route_point_sheet.dart';

/// M3 · Eve dönüş modu: Nereden/Nereye kartı (M3.a), harita şeridi (düz çizgi + ~1 km koridor), koridordaki ilanlar.
class M3EveDonusScreen extends ConsumerStatefulWidget {
  const M3EveDonusScreen({super.key});

  @override
  ConsumerState<M3EveDonusScreen> createState() => _M3EveDonusScreenState();
}

class _M3EveDonusScreenState extends ConsumerState<M3EveDonusScreen> {
  static const _corridorM = 1000;

  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Sona yaklaşınca sonraki sayfa (sözleşme `meta`; notifier aynı anda tek istek atar).
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) ref.read(routeListingsProvider.notifier).loadMore();
    });
    // Varsayılanlar: Nereden = şu anki konum, Nereye = kayıtlı Ev (yalnız boşsa doldur).
    ref.listenManual(discoverOriginProvider, (_, next) {
      final o = next.value;
      if (o == null || ref.read(routeEndpointsProvider).from != null) return;
      ref
          .read(routeEndpointsProvider.notifier)
          .setFrom(RoutePoint(kind: RoutePointKind.current, title: 'Şu anki konumum', point: o));
    }, fireImmediately: true);
    ref.listenManual(addressesProvider, (_, next) {
      final list = next.value;
      if (list == null || ref.read(routeEndpointsProvider).to != null) return;
      final home = addressOf(list, 'home');
      if (home != null) ref.read(routeEndpointsProvider.notifier).setTo(routePointFromAddress(home));
    }, fireImmediately: true);
  }

  Future<void> _pick({required bool isFrom}) async {
    final e = ref.read(routeEndpointsProvider);
    final p = await showRoutePointSheet(context, isFrom: isFrom, current: isFrom ? e.from : e.to);
    if (p == null) return;
    final n = ref.read(routeEndpointsProvider.notifier);
    isFrom ? n.setFrom(p) : n.setTo(p);
  }

  void _close() {
    ref.read(routeEndpointsProvider.notifier).reset();
    context.go(AppRoutes.discover);
  }

  @override
  Widget build(BuildContext context) {
    final e = ref.watch(routeEndpointsProvider);
    final addresses = ref.watch(addressesProvider.select((a) => a.value)) ?? const <Address>[];
    final home = addressOf(addresses, 'home');
    final work = addressOf(addresses, 'work');
    final total = ref.watch(routeListingsProvider.select((a) => a.hasValue ? (a.value?.page.total ?? 0) : null));
    final listings = ref.watch(routeListingsProvider.select((a) => a.value?.page.items ?? const <Listing>[]));
    final filterCount = ref.watch(routeFiltersProvider.select((f) => f.activeCount));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Geri',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : _close(),
        ),
        title: const Text('Eve dönüş'),
        actions: [
          TextButton(
            onPressed: _close,
            child: Text('Kapat', style: AppTextStyles.link.copyWith(fontSize: 13)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(routeListingsProvider);
          await ref.read(routeListingsProvider.future).catchError((_) => null);
        },
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RouteCard(
                      endpoints: e,
                      onFrom: () => _pick(isFrom: true),
                      onTo: () => _pick(isFrom: false),
                      onSwap: ref.read(routeEndpointsProvider.notifier).swap,
                    ),
                    if (e.same)
                      const Padding(
                        padding: EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          'Başlangıç ve varış aynı olamaz.',
                          style: TextStyle(color: AppColors.err, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    if (home != null && work != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            DiscoverChip(
                              small: true,
                              label: 'İş → Ev',
                              icon: e.from?.kind == RoutePointKind.work && e.to?.kind == RoutePointKind.home
                                  ? Icons.check_rounded
                                  : null,
                              selected: e.from?.kind == RoutePointKind.work && e.to?.kind == RoutePointKind.home,
                              onTap: () => ref
                                  .read(routeEndpointsProvider.notifier)
                                  .set(routePointFromAddress(work), routePointFromAddress(home)),
                            ),
                            DiscoverChip(
                              small: true,
                              label: 'Ev → İş',
                              icon: e.from?.kind == RoutePointKind.home && e.to?.kind == RoutePointKind.work
                                  ? Icons.check_rounded
                                  : null,
                              selected: e.from?.kind == RoutePointKind.home && e.to?.kind == RoutePointKind.work,
                              onTap: () => ref
                                  .read(routeEndpointsProvider.notifier)
                                  .set(routePointFromAddress(home), routePointFromAddress(work)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: SizedBox(
                  height: 190,
                  child: _RouteMap(endpoints: e, listings: listings, corridorM: _corridorM),
                ),
              ),
            ),
            if (e.complete && !e.same) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              total != null ? 'Yolunun üstünde $total ilan' : 'Yolunun üstündeki ilanlar',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
                            ),
                            InkWell(
                              onTap: () => AppSnack.show(
                                'Şimdilik iki nokta arası düz çizgiye 1 km\'den yakın ilanları gösteriyoruz.',
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Koridor ~1 km', style: AppTextStyles.caption),
                                  SizedBox(width: 4),
                                  Icon(Icons.info_outline_rounded, size: 15, color: AppColors.mute),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      DiscoverChip(
                        small: true,
                        margin: EdgeInsets.zero,
                        label: 'Filtrele',
                        icon: Icons.tune_rounded,
                        selected: filterCount > 0,
                        count: filterCount,
                        onTap: () => showFilterSheet(context, ref, routeMode: true),
                      ),
                    ],
                  ),
                ),
              ),
              const _RouteResults(),
            ] else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                sliver: SliverToBoxAdapter(child: _Guidance(hasAddresses: home != null || work != null)),
              ),
          ],
        ),
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.endpoints, required this.onFrom, required this.onTo, required this.onSwap});
  final RouteEndpoints endpoints;
  final VoidCallback onFrom;
  final VoidCallback onTo;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                _PointRow(
                  key: const Key('route-from'),
                  label: 'Nereden',
                  point: endpoints.from,
                  icon: Icons.my_location_rounded,
                  iconColor: AppColors.user,
                  onTap: onFrom,
                ),
                const Divider(height: 1, color: AppColors.line),
                _PointRow(
                  key: const Key('route-to'),
                  label: 'Nereye',
                  point: endpoints.to,
                  icon: endpoints.to?.kind == RoutePointKind.work ? Icons.work_rounded : Icons.home_rounded,
                  iconColor: AppColors.primary,
                  onTap: onTo,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Yer değiştir',
            onPressed: onSwap,
            icon: const Icon(Icons.swap_vert_rounded, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _PointRow extends StatelessWidget {
  const _PointRow({
    super.key,
    required this.label,
    required this.point,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final RoutePoint? point;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mute),
                  ),
                  Text(
                    point?.display ?? 'Seç',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: point == null ? AppColors.placeholder : AppColors.ink,
                    ),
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

class _Guidance extends StatelessWidget {
  const _Guidance({required this.hasAddresses});
  final bool hasAddresses;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const NoteBox(text: 'Nereden ve nereye gideceğini seç.', icon: Icons.route_rounded),
        if (!hasAddresses) ...[
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Ev ve iş adresini kaydedersen tek dokunuşla seçersin.', style: AppTextStyles.body),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Adres ekle',
                  icon: Icons.add_rounded,
                  size: AppButtonSize.medium,
                  variant: AppButtonVariant.outline,
                  onPressed: () => context.push(AppRoutes.addressNew),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Harita şeridi: başlangıç/bitiş, düz kesikli çizgi, ~1 km yarı saydam koridor, koridordaki esnaf pinleri.
class _RouteMap extends ConsumerWidget {
  const _RouteMap({required this.endpoints, required this.listings, required this.corridorM});
  final RouteEndpoints endpoints;
  final List<Listing> listings;
  final int corridorM;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final from = endpoints.from?.point;
    final to = endpoints.to?.point;
    final origin = ref.watch(discoverOriginProvider.select((a) => a.value));
    final pts = [?from, ?to];

    // Şube başına bir pin (puan + koridordaki ilan sayısı).
    final byBranch = <String, (Branch, Business?, int)>{};
    for (final l in listings) {
      final b = l.branch;
      if (b == null) continue;
      final cur = byBranch[b.id];
      byBranch[b.id] = (b, l.business, (cur?.$3 ?? 0) + 1);
    }

    return ColoredBox(
      color: AppColors.segmentBg,
      child: FlutterMap(
        key: ValueKey('${from?.latitude},${from?.longitude}-${to?.latitude},${to?.longitude}'),
        options: MapOptions(
          initialCenter: pts.isEmpty ? (origin ?? const LatLng(kDefaultCenterLat, kDefaultCenterLng)) : pts.first,
          initialZoom: 14,
          initialCameraFit: pts.length == 2 && !endpoints.same
              ? CameraFit.bounds(bounds: LatLngBounds.fromPoints(pts), padding: const EdgeInsets.all(36))
              : null,
          backgroundColor: AppColors.segmentBg,
          interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        ),
        children: [
          const DiscoverTileLayer(),
          if (from != null && to != null)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [from, to],
                  strokeWidth: corridorM * 2.0,
                  useStrokeWidthInMeter: true,
                  strokeCap: StrokeCap.round,
                  color: AppColors.accent.withValues(alpha: .32),
                ),
                Polyline(
                  points: [from, to],
                  strokeWidth: 3,
                  color: AppColors.primary,
                  pattern: StrokePattern.dashed(segments: [7, 6]),
                ),
              ],
            ),
          MarkerLayer(
            markers: [
              if (from != null) userMarker(from),
              if (to != null)
                Marker(
                  point: to,
                  width: 30,
                  height: 30,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: Icon(
                      endpoints.to?.kind == RoutePointKind.work ? Icons.work_rounded : Icons.home_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              for (final v in byBranch.values)
                businessPinMarker(
                  point: LatLng(v.$1.lat, v.$1.lng),
                  rating: v.$2?.rating,
                  count: v.$3,
                  onTap: v.$2 == null ? null : () => context.push(AppRoutes.business(v.$2!.id)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Koridor sonuçları (tek sliver): yükleniyor / hata / boş / ızgara.
class _RouteResults extends ConsumerWidget {
  const _RouteResults();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(routeListingsProvider);
    if (result.isLoading) {
      return const SliverToBoxAdapter(child: SizedBox(height: 540, child: SkeletonListingGrid(count: 4)));
    }
    if (result.hasError) {
      return SliverToBoxAdapter(
        child: SizedBox(
          height: 320,
          child: ErrorState(error: result.error, onRetry: () => ref.invalidate(routeListingsProvider)),
        ),
      );
    }
    final items = result.value?.page.items ?? const <Listing>[];
    if (items.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyState(
          compact: true,
          icon: Icons.route_rounded,
          title: 'Yolunun üstünde şu an ilan yok.',
          actions: [
            AppButton(
              label: 'Normal aramaya dön',
              variant: AppButtonVariant.outline,
              onPressed: () => context.go(AppRoutes.discoverList),
            ),
          ],
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: kListingCardExtent,
        ),
        itemCount: items.length,
        itemBuilder: (context, i) => ListingCard(
          listing: items[i],
          distanceLabel: routeDistanceLabel(items[i].distanceM),
          distanceIcon: Icons.route_rounded,
          onTap: () => context.push(AppRoutes.listing(items[i].id)),
        ),
      ),
    );
  }
}
