import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/models/domain.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';

/// Izgara kartının sabit yüksekliği (M2, M3, Vitrin, esnaf profili 2 sütun ızgarası için `mainAxisExtent`).
const double kListingCardExtent = 262;

/// İlan kartı (tasarım `.lc`): fotoğraf + rozetler, ad, fiyat, uzaklık, teslim saati, esnaf + puan.
///
/// Bağımsız: yalnız [Listing] alır, dokunuşu [onTap] ile verir. Başka feature'lar da import edebilir:
/// `import 'package:gunsonu/features/discover/presentation/widgets/listing_card.dart';`
class ListingCard extends StatelessWidget {
  const ListingCard({
    super.key,
    required this.listing,
    this.onTap,
    this.distanceLabel,
    this.distanceIcon = Icons.near_me_outlined,
    this.showBusiness = true,
  });

  final Listing listing;
  final VoidCallback? onTap;

  /// Uzaklık satırını ezer (M3: "Rotadan 300 m"). Verilmezse `Fmt.distance(listing.distanceM)` ("—" konumsuz).
  final String? distanceLabel;
  final IconData distanceIcon;
  final bool showBusiness;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final badges = <Widget>[
      if (l.isSurprise) const AppBadge('Sürpriz paket'),
      if (l.hasContainerDiscount)
        AppBadge('Kabını getir −${Fmt.money(l.containerDiscount!)}', variant: BadgeVariant.light),
      if (l.stock > 0 && l.stock <= 2) AppBadge('Son ${l.stock}', variant: BadgeVariant.error),
    ];
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 118,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ListingPhoto(listing: l),
                  if (badges.isNotEmpty)
                    Positioned(
                      left: 8,
                      top: 8,
                      right: 8,
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final b in badges)
                            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: b),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              // Büyük yazı ölçeğinde taşma yerine kırpılır (ızgara sabit yükseklikli).
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 34,
                      child: Text(
                        l.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700, height: 1.3),
                      ),
                    ),
                    const SizedBox(height: 4),
                    PriceRow(price: l.price, oldPrice: l.oldPrice, discountPercent: l.discountPercent),
                    const SizedBox(height: 4),
                    _Meta(icon: distanceIcon, text: distanceLabel ?? Fmt.distance(l.distanceM)),
                    const SizedBox(height: 4),
                    _Meta(icon: Icons.schedule_rounded, text: Fmt.pickupWindow(l.pickupStart, l.pickupEnd)),
                    if (showBusiness && l.business != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              l.business!.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                            ),
                          ),
                          const SizedBox(width: 4),
                          RatingText(rating: l.business!.rating, fontSize: 11.5),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.mute),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: AppColors.mute),
          ),
        ),
      ],
    );
  }
}

/// "★ 4,8" (bakır) ya da puansız esnafta "Yeni".
class RatingText extends StatelessWidget {
  const RatingText({super.key, required this.rating, this.fontSize = 12});
  final Rating? rating;
  final double fontSize;

  static bool hasRating(Rating? r) => r != null && r.count > 0 && r.average > 0;

  @override
  Widget build(BuildContext context) {
    final r = rating;
    return Text(
      hasRating(r) ? '★ ${Fmt.rating(r!.average)}' : 'Yeni',
      style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w800, color: AppColors.secondary),
    );
  }
}

/// İlan fotoğrafı; fotoğraf yoksa kategori renkli zemin + emoji (tasarım `.ph .p-*`).
class ListingPhoto extends StatelessWidget {
  const ListingPhoto({super.key, required this.listing, this.emojiSize = 46});
  final Listing listing;
  final double emojiSize;

  // Tasarım `.p-*` geçişleri (yalnız fotoğrafsız ilan zemini; tema tokenı değil, görsel yer tutucu).
  static const _gradients = <String, List<Color>>{
    'pastane-tatli': [Color(0xFFF6DCD2), Color(0xFFE4A58C), Color(0xFF9E4E36)],
    'firin-ekmek-pogaca': [Color(0xFFF7E6C6), Color(0xFFE0B272), Color(0xFFA8693F)],
    'ev-yemegi-lokanta': [Color(0xFFF6DDBA), Color(0xFFE39B57), Color(0xFFA0522A)],
    'kahvaltilik': [Color(0xFFEEDCC8), Color(0xFFB98A66), Color(0xFF6A4331)],
    'meyve-sebze': [Color(0xFFF8EBCF), Color(0xFFDDBA7F), Color(0xFFAE8244)],
    'market-paketli-urun': [Color(0xFFF5E2C4), Color(0xFFD7A060), Color(0xFF8E5630)],
    'surpriz': [Color(0xFFF1E1D0), Color(0xFFCFA27B), Color(0xFF7E4A33)],
  };
  static const _fallback = [Color(0xFFF1DCC6), Color(0xFFD69A63), Color(0xFFA8693F)]; // accent, secondary (açık palet)
  static const _emoji = <String, String>{
    'pastane-tatli': '🎂',
    'firin-ekmek-pogaca': '🥖',
    'ev-yemegi-lokanta': '🍲',
    'kahvaltilik': '🥐',
    'meyve-sebze': '🍎',
    'market-paketli-urun': '🛒',
    'diger': '🍽️',
  };

  @override
  Widget build(BuildContext context) {
    final fallback = _PhotoPlaceholder(listing: listing, emojiSize: emojiSize);
    if (listing.photos.isEmpty) return fallback;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, c) => CachedNetworkImage(
        imageUrl: listing.photos.first,
        fit: BoxFit.cover,
        // Gösterim boyutunda decode (tam boyut bitmap belleğe alınmaz).
        memCacheWidth: c.hasBoundedWidth ? (c.maxWidth * dpr).round() : null,
        placeholder: (_, _) => ColoredBox(color: AppColors.skeleton),
        errorWidget: (_, _, _) => fallback,
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({required this.listing, required this.emojiSize});
  final Listing listing;
  final double emojiSize;

  @override
  Widget build(BuildContext context) {
    final cat = listing.category?.id;
    final key = listing.isSurprise && cat == null ? 'surpriz' : cat;
    final colors = ListingPhoto._gradients[key] ?? ListingPhoto._fallback;
    final emoji = listing.isSurprise && cat == null ? '🎁' : (ListingPhoto._emoji[cat] ?? '🍽️');
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
          stops: const [0, .55, 1],
        ),
      ),
      child: Center(
        child: Text(emoji, style: TextStyle(fontSize: emojiSize, height: 1)),
      ),
    );
  }
}
