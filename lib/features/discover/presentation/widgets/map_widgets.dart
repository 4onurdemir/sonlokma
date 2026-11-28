import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/env.dart';
import '../../../../core/models/domain.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/discover_providers.dart';
import 'listing_card.dart';

/// OSM karo katmanı (API anahtarsız). Testte `discoverMapTilesProvider` false → karo yok.
class DiscoverTileLayer extends ConsumerWidget {
  const DiscoverTileLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(discoverMapTilesProvider)) return const SizedBox.shrink();
    return TileLayer(urlTemplate: AppEnv.osmTileUrl, userAgentPackageName: 'dev.onurdemir.gunsonu', maxNativeZoom: 19);
  }
}

/// Kullanıcı noktası (tasarım `.me`).
Marker userMarker(LatLng p) => Marker(
  point: p,
  width: 44,
  height: 44,
  child: Center(
    child: Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: AppColors.user,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x292F6FDE), spreadRadius: 12),
          BoxShadow(color: Color(0x4D000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
    ),
  ),
);

/// Esnaf pini (tasarım `.pin`): "★ 4,8" + ilan sayısı; puansızda "Yeni". Seçili: espresso dolgu.
class BusinessPin extends StatelessWidget {
  const BusinessPin({super.key, required this.rating, required this.count, this.selected = false, this.onTap});

  final Rating? rating;
  final int count;
  final bool selected;
  final VoidCallback? onTap;

  static const double width = 110;
  static const double height = 46;

  @override
  Widget build(BuildContext context) {
    final bg = selected ? AppColors.primary : AppColors.surface;
    final fg = selected ? Colors.white : AppColors.primary;
    final rated = RatingText.hasRating(rating);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Transform.scale(
              scale: selected ? 1.12 : 1, // seçili değilken birim dönüşüm (ek katman maliyeti yok)
              alignment: Alignment.bottomCenter,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 3, 4, 3),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary, width: 1.5),
                  boxShadow: const [BoxShadow(color: Color(0x382A1812), blurRadius: 8, offset: Offset(0, 3))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (rated)
                      Text(
                        '★ ${Fmt.rating(rating!.average)}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(6)),
                        child: const Text(
                          'Yeni',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                      ),
                    const SizedBox(width: 5),
                    Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      height: 20,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.accent : AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: selected ? AppColors.onAccent : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -6),
            child: Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: bg,
                  border: const Border(
                    right: BorderSide(color: AppColors.primary, width: 1.5),
                    bottom: BorderSide(color: AppColors.primary, width: 1.5),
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

/// Pin marker'ı: alt ucu noktaya oturur.
Marker businessPinMarker({
  required LatLng point,
  required Rating? rating,
  required int count,
  bool selected = false,
  VoidCallback? onTap,
  Key? key,
}) => Marker(
  key: key,
  point: point,
  width: BusinessPin.width,
  height: BusinessPin.height,
  alignment: Alignment.topCenter,
  child: BusinessPin(rating: rating, count: count, selected: selected, onTap: onTap),
);

/// Esnaf logosu; yoksa ya da yüklenemezse baş harfler.
class BusinessLogo extends StatelessWidget {
  const BusinessLogo({super.key, required this.business, this.size = 48});
  final Business business;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initials = business.displayName
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first.toUpperCase())
        .join();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(size * .3)),
      child: Text(
        initials,
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontWeight: FontWeight.w800,
          fontSize: size * .35,
          color: AppColors.primary,
        ),
      ),
    );
    final url = business.logoUrl;
    if (url == null || url.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .3),
      child: CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        fit: BoxFit.cover,
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      ),
    );
  }
}

/// M1.a Pin önizleme (modal olmayan sheet): esnaf, ilk 2 ilan, "Profile git", "+N ilan daha".
class PinPreviewSheet extends StatelessWidget {
  const PinPreviewSheet({super.key, required this.pin, required this.onClose});
  final MapPin pin;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final b = pin.business;
    final r = b.rating;
    final meta = [
      if (RatingText.hasRating(r)) '${r!.count} değerlendirme' else 'Yeni esnaf',
      if (pin.distanceM != null) Fmt.distance(pin.distanceM),
    ].join(' · ');
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        boxShadow: [BoxShadow(color: Color(0x382A1812), blurRadius: 24, offset: Offset(0, -6))],
      ),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 6, bottom: 14),
              decoration: BoxDecoration(color: AppColors.sheetHandle, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BusinessLogo(business: b),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            b.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.h3,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, size: 18, color: AppColors.secondary),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        children: [
                          if (RatingText.hasRating(r))
                            TextSpan(
                              text: '★ ${Fmt.rating(r!.average)} · ',
                              style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w800),
                            ),
                          TextSpan(text: meta),
                        ],
                      ),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Kapat',
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final l in pin.previewListings) ...[_PreviewRow(listing: l), const SizedBox(height: 8)],
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Profile git',
              icon: Icons.arrow_forward_rounded,
              size: AppButtonSize.medium,
              expand: false,
              onPressed: () => context.push(AppRoutes.business(b.id)),
            ),
          ),
          if (pin.moreCount > 0) ...[
            const SizedBox(height: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.push(AppRoutes.business(b.id)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text('+${pin.moreCount} ilan daha', textAlign: TextAlign.center, style: AppTextStyles.caption),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.listing});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.button),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.listing(l.id)),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox.square(dimension: 52, child: ListingPhoto(listing: l, emojiSize: 26)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${Fmt.pickupWindow(l.pickupStart, l.pickupEnd)} · ${l.stock} adet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Fmt.money(l.price), style: AppTextStyles.priceNew.copyWith(fontSize: 16)),
                  if (l.oldPrice != null) Text(Fmt.money(l.oldPrice!), style: AppTextStyles.priceOld),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Harita üstü yüzen kare buton (tasarım `.mfab`).
class MapFab extends StatelessWidget {
  const MapFab({super.key, required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: AppColors.surface,
        elevation: 4,
        shadowColor: const Color(0x662A1812),
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onTap,
          child: SizedBox.square(dimension: 48, child: Icon(icon, color: AppColors.primary)),
        ),
      ),
    );
  }
}
