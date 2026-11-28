import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../guide/guide_controller.dart';
import '../../../guide/presentation/coach_trigger.dart';
import '../../providers/discover_providers.dart';
import '../widgets/discover_sheets.dart';
import '../widgets/discover_top_bar.dart';
import '../widgets/map_widgets.dart';

/// M1 · Keşfet · Harita: ortak üst çubuk, flutter_map + OSM, şube pinleri, M1.a pin önizleme,
/// "Konumuma dön", "Bu bölgede ara", alt bilgi kapsülü, konumsuz mod.
class M1HaritaScreen extends ConsumerStatefulWidget {
  const M1HaritaScreen({super.key});

  @override
  ConsumerState<M1HaritaScreen> createState() => _M1HaritaScreenState();
}

class _M1HaritaScreenState extends ConsumerState<M1HaritaScreen> {
  static const _defaultCenter = LatLng(kDefaultCenterLat, kDefaultCenterLng);
  static const _zoom = 14.5;

  final _map = MapController();
  bool _mapReady = false;
  bool _moved = false; // kullanıcı haritayı kaydırdı → "Bu bölgede ara"
  String? _selectedBranchId;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _moveTo(LatLng p, [double? zoom]) {
    if (_mapReady) _map.move(p, zoom ?? _map.camera.zoom);
  }

  void _myLocation() {
    final origin = ref.read(discoverOriginProvider).value;
    if (origin == null) {
      context.push(AppRoutes.locationPermission);
      return;
    }
    ref.read(mapSearchAreaProvider.notifier).set(null);
    setState(() => _moved = false);
    _moveTo(origin, _zoom);
  }

  void _searchHere() {
    if (!_mapReady) return;
    // Yalnız görünür alan: merkez + köşeye uzaklık (0,5–10 km).
    final cam = _map.camera;
    final km = const Distance().as(LengthUnit.Meter, cam.center, cam.visibleBounds.northWest) / 1000;
    ref.read(mapSearchAreaProvider.notifier).set(MapSearchArea(cam.center, km.clamp(.5, 10).toDouble()));
    setState(() {
      _moved = false;
      _selectedBranchId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(discoverOriginProvider, (prev, next) {
      final p = next.value;
      if (p != null && prev?.value != p && ref.read(mapSearchAreaProvider) == null) _moveTo(p, _zoom);
    });

    final origin = ref.watch(discoverOriginProvider.select((a) => a.value));
    final radiusKm = ref.watch(discoverFiltersProvider.select((f) => f.radiusKm));
    final pinsAsync = ref.watch(mapPinsProvider);
    final pins = pinsAsync.value?.pins ?? const <MapPin>[];
    final selected = pins.where((p) => p.branch.id == _selectedBranchId).firstOrNull;
    final area = ref.watch(mapSearchAreaProvider);
    final circleCenter = area?.center ?? origin;
    final circleKm = area?.radiusKm ?? radiusKm;

    return CoachTrigger(
      role: GuideRole.customer,
      location: AppRoutes.discover,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            const DiscoverTopBar(view: DiscoverView.map, guideTargets: true),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: AppColors.segmentBg,
                      child: FlutterMap(
                        mapController: _map,
                        options: MapOptions(
                          initialCenter: origin ?? _defaultCenter,
                          initialZoom: _zoom,
                          minZoom: 10,
                          maxZoom: 18,
                          backgroundColor: AppColors.segmentBg,
                          interactionOptions: const InteractionOptions(
                            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                          ),
                          onMapReady: () => _mapReady = true,
                          onTap: (_, _) => setState(() => _selectedBranchId = null),
                          onPositionChanged: (_, hasGesture) {
                            if (hasGesture && !_moved) setState(() => _moved = true);
                          },
                        ),
                        children: [
                          const DiscoverTileLayer(),
                          if (circleCenter != null)
                            CircleLayer(
                              circles: [
                                CircleMarker(
                                  point: circleCenter,
                                  radius: circleKm * 1000,
                                  useRadiusInMeter: true,
                                  color: AppColors.accent.withValues(alpha: .08),
                                  borderColor: AppColors.mapInk.withValues(alpha: .45),
                                  borderStrokeWidth: 1.5,
                                ),
                              ],
                            ),
                          MarkerLayer(
                            markers: [
                              if (origin != null) userMarker(origin),
                              for (final p in pins)
                                businessPinMarker(
                                  key: ValueKey('pin-${p.branch.id}'),
                                  point: LatLng(p.branch.lat, p.branch.lng),
                                  rating: p.business.rating,
                                  count: p.activeListingCount,
                                  selected: p.branch.id == _selectedBranchId,
                                  onTap: () {
                                    setState(() => _selectedBranchId = p.branch.id);
                                    _moveTo(LatLng(p.branch.lat, p.branch.lng));
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (pinsAsync.isLoading)
                    const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 3)),
                  if (pinsAsync.hasError && !pinsAsync.isLoading)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Material(
                        color: AppColors.errSoft,
                        child: InkWell(
                          onTap: () => ref.invalidate(mapPinsProvider),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            child: Text(
                              'İlanlar yüklenemedi · Tekrar dene',
                              style: TextStyle(color: AppColors.err, fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_moved)
                    Positioned(
                      top: 12,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: AppButton(
                          label: 'Bu bölgede ara',
                          icon: Icons.search_rounded,
                          size: AppButtonSize.small,
                          variant: AppButtonVariant.secondary,
                          expand: false,
                          onPressed: _searchHere,
                        ),
                      ),
                    ),
                  if (selected == null) ...[
                    Positioned(
                      right: 14,
                      bottom: 60,
                      child: MapFab(icon: Icons.my_location_rounded, tooltip: 'Konumuma dön', onTap: _myLocation),
                    ),
                    if (pinsAsync.hasValue && pins.isEmpty && !pinsAsync.isLoading)
                      Positioned(left: 12, right: 12, bottom: 12, child: _EmptyMapCard(hasLocation: origin != null))
                    else if (pinsAsync.hasValue)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 14,
                        child: Center(
                          child: _InfoPill(
                            text:
                                'Yakınında ${pinsAsync.value!.businessCount} esnaf, ${pinsAsync.value!.listingCount} ilan',
                          ),
                        ),
                      ),
                  ] else
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: PinPreviewSheet(
                        key: const Key('pin-preview'),
                        pin: selected,
                        onClose: () => setState(() => _selectedBranchId = null),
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

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: const [BoxShadow(color: Color(0x332A1812), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.storefront_rounded, size: 17, color: AppColors.secondary),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}

/// M1 boş durum kartı.
class _EmptyMapCard extends ConsumerWidget {
  const _EmptyMapCard({required this.hasLocation});
  final bool hasLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Yakınında şu an ilan yok. Uzaklığı artırmayı ya da filtreleri temizlemeyi dene.',
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Uzaklığı artır',
                  size: AppButtonSize.medium,
                  variant: AppButtonVariant.outline,
                  onPressed: hasLocation ? () => showFilterSheet(context, ref) : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppButton(
                  label: 'Filtreleri temizle',
                  size: AppButtonSize.medium,
                  onPressed: () => ref.read(discoverFiltersProvider.notifier).clear(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
