import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../../core/config/env.dart';
import '../../../../core/models/domain.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';

/// Esnaf ekranlarının ortak parçaları (tasarım sınıfları: .ph, .avatar, .kv, .seg, .tabs, .chp, .stars, .sec-h).

const kUserAgentPackage = 'dev.onurdemir.gunsonu';

/// Kategoriye göre yer tutucu ikon.
IconData categoryIcon(String? categoryId, {bool surprise = false}) {
  if (surprise) return Icons.redeem_rounded;
  return switch (categoryId) {
    'pastane-tatli' => Icons.cake_rounded,
    'firin-ekmek-pogaca' => Icons.bakery_dining_rounded,
    'ev-yemegi-lokanta' => Icons.ramen_dining_rounded,
    'kahvaltilik' => Icons.egg_alt_rounded,
    'meyve-sebze' => Icons.eco_rounded,
    'market-paketli-urun' => Icons.local_grocery_store_rounded,
    _ => Icons.restaurant_rounded,
  };
}

/// Ürün görseli (.ph): ağ URL'si, yerel dosya ya da tema renkli yer tutucu.
class ListingThumb extends StatelessWidget {
  const ListingThumb({
    super.key,
    this.listing,
    this.photo,
    this.width,
    this.height = 52,
    this.radius = 10,
    this.iconSize,
    this.overlay,
  });

  final Listing? listing;
  final String? photo;
  final double? width;
  final double height;
  final double radius;
  final double? iconSize;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final src = photo ?? listing?.photos.firstOrNull;
    final placeholder = PhotoPlaceholder(
      icon: categoryIcon(listing?.category?.id, surprise: listing?.isSurprise ?? false),
      iconSize: iconSize ?? (height * 0.46).clamp(18, 80),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(src: src, placeholder: placeholder),
            ?overlay,
          ],
        ),
      ),
    );
  }
}

/// Ağ / yerel dosya / boş → yer tutucu. Hata durumunda da yer tutucu.
class AppImage extends StatelessWidget {
  const AppImage({super.key, required this.src, required this.placeholder, this.fit = BoxFit.cover});
  final String? src;
  final Widget placeholder;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final s = src;
    if (s == null || s.isEmpty) return placeholder;
    // Gösterim boyutu × DPR kadar decode (tam boyut bellek yemesin).
    return LayoutBuilder(
      builder: (context, c) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final w = c.maxWidth.isFinite ? (c.maxWidth * dpr).round() : null;
        final h = c.maxHeight.isFinite ? (c.maxHeight * dpr).round() : null;
        if (s.startsWith('http')) {
          return CachedNetworkImage(
            imageUrl: s,
            fit: fit,
            memCacheWidth: w,
            memCacheHeight: w == null ? h : null,
            placeholder: (_, _) => placeholder,
            errorWidget: (_, _, _) => placeholder,
          );
        }
        return Image.file(File(s), fit: fit, cacheWidth: w, errorBuilder: (_, _, _) => placeholder);
      },
    );
  }
}

class PhotoPlaceholder extends StatelessWidget {
  const PhotoPlaceholder({super.key, this.icon = Icons.restaurant_rounded, this.iconSize = 26});
  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppPalette.light.accentSoft, AppPalette.light.accent, AppPalette.light.secondary],
          stops: [0, .6, 1],
        ),
      ),
      child: Center(
        child: Icon(icon, size: iconSize, color: AppPalette.light.surface),
      ),
    );
  }
}

/// Logo dairesi (.logo): görsel yoksa baş harfler.
class BusinessLogo extends StatelessWidget {
  const BusinessLogo({super.key, required this.name, this.url, this.size = 48, this.border = false});
  final String name;
  final String? url;
  final double size;
  final bool border;

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final raw = parts.first.substring(0, 1) + (parts.length > 1 ? parts[1].substring(0, 1) : '');
    return raw.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: AppColors.accentSoft,
      alignment: Alignment.center,
      child: name.trim().isEmpty
          ? Icon(Icons.storefront_outlined, size: size * .42, color: AppColors.heading)
          : Text(
              initialsOf(name),
              style: AppTextStyles.h3.copyWith(fontSize: size * .36, fontWeight: FontWeight.w800),
            ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: border ? Colors.white.withValues(alpha: .3) : AppColors.line, width: border ? 2 : 1),
      ),
      child: ClipOval(
        child: AppImage(src: url, placeholder: fallback),
      ),
    );
  }
}

/// Müşteri baş harfleri (.avatar).
class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar(this.initials, {super.key, this.size = 40, this.background});
  final String initials;
  final double size;
  final Color? background; // varsayılan: accentSoft

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background ?? AppColors.accentSoft, shape: BoxShape.circle),
      child: Text(
        initials,
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * .34, color: AppColors.heading),
      ),
    );
  }
}

/// Anahtar-değer satırı (.kv / .kv.tot).
class KvRow extends StatelessWidget {
  const KvRow(this.label, this.value, {super.key, this.total = false, this.valueColor});
  final String label;
  final String value;
  final bool total;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: EdgeInsets.only(top: total ? 10 : 3, bottom: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: total
                  ? AppTextStyles.body.copyWith(fontSize: 16, fontWeight: FontWeight.w700)
                  : AppTextStyles.small.copyWith(color: AppColors.mute, fontSize: 13.5),
            ),
          ),
          Text(
            value,
            style: total
                ? AppTextStyles.h3.copyWith(fontSize: 20, fontWeight: FontWeight.w800, color: valueColor)
                : AppTextStyles.small.copyWith(fontWeight: FontWeight.w700, fontSize: 13.5, color: valueColor),
          ),
        ],
      ),
    );
    if (!total) return row;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line2)),
      ),
      child: row,
    );
  }
}

/// Segment (.seg). `dark`: kamera üstünde yarı saydam.
class AppSegment<T> extends StatelessWidget {
  const AppSegment({super.key, required this.options, required this.value, required this.onChanged, this.dark = false});

  final List<(T, String, IconData?)> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: dark ? AppPalette.light.surface.withValues(alpha: .16) : AppColors.segmentBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          for (final (v, label, icon) in options)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onChanged == null ? null : () => onChanged!(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  decoration: BoxDecoration(
                    color: v == value ? AppColors.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: v == value
                        ? [
                            BoxShadow(
                              color: AppPalette.light.ink.withValues(alpha: .14),
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[Icon(icon, size: 18, color: _fg(v == value)), const SizedBox(width: 6)],
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: _fg(v == value)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _fg(bool on) {
    if (on) return AppColors.heading;
    return dark ? Colors.white.withValues(alpha: .85) : AppColors.mute;
  }
}

/// Sayaçlı sekmeler (.tabs / .tabs.dk).
class CountTabs extends StatelessWidget {
  const CountTabs({
    super.key,
    required this.tabs,
    required this.index,
    required this.onTap,
    this.dark = false,
    this.scrollable = false,
  });

  final List<(String, int?)> tabs;
  final int index;
  final ValueChanged<int> onTap;
  final bool dark;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    Widget tab(int i) {
      final (label, count) = tabs[i];
      final on = i == index;
      final fg = dark
          ? (on ? Colors.white : Colors.white.withValues(alpha: .7))
          : (on ? AppColors.heading : AppColors.mute);
      final emBg = dark
          ? (on ? AppColors.accent : Colors.white.withValues(alpha: .16))
          : (on ? AppColors.heading : AppColors.muteSoft);
      final emFg = dark ? (on ? AppColors.onAccent : Colors.white) : (on ? AppColors.onHeading : AppColors.mute);
      return InkWell(
        onTap: () => onTap(i),
        child: Container(
          padding: EdgeInsets.fromLTRB(scrollable ? 10 : 2, 13, scrollable ? 10 : 2, 11),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: on ? (dark ? AppColors.accent : AppColors.heading) : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: fg),
              ),
              if (count != null) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(color: emBg, borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    '$count',
                    style: TextStyle(fontSize: 10.5, height: 17 / 10.5, fontWeight: FontWeight.w700, color: emFg),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: dark ? AppColors.primary : AppColors.background,
        border: dark ? null : Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: scrollable
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(children: [for (var i = 0; i < tabs.length; i++) tab(i)]),
            )
          : Row(children: [for (var i = 0; i < tabs.length; i++) Expanded(child: tab(i))]),
    );
  }
}

/// Seçim çipi (.chp / .chp.sm).
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.label, required this.selected, this.onTap, this.icon, this.small = true});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final showIcon = icon ?? (selected && small ? null : null);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: small ? 30 : 34,
        padding: EdgeInsets.symmetric(horizontal: small ? 10 : 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: selected ? AppColors.accent : AppColors.line2, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon != null) ...[Icon(showIcon, size: 18, color: AppColors.heading), const SizedBox(width: 6)],
            Text(
              label,
              style: TextStyle(
                fontSize: small ? 12.5 : 13,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.heading : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// İlan durumu rozeti (Yayında / Tükendi / Süresi doldu / Kaldırıldı).
class ListingStatusBadge extends StatelessWidget {
  const ListingStatusBadge(this.status, {super.key});
  final LabeledValue status;

  @override
  Widget build(BuildContext context) => AppBadge(
    status.label,
    variant: switch (status.value) {
      'active' => BadgeVariant.okFilled,
      'sold_out' => BadgeVariant.warn,
      'removed' => BadgeVariant.error,
      _ => BadgeVariant.mute,
    },
  );
}

/// Yıldız seçici (.stars).
class StarPicker extends StatelessWidget {
  const StarPicker({super.key, required this.value, this.onChanged, this.size = 36});
  final int value;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            key: ValueKey('star-$i'),
            onTap: onChanged == null ? null : () => onChanged!(i),
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Icon(Icons.star_rounded, size: size, color: i <= value ? AppColors.secondary : AppColors.line2),
            ),
          ),
      ],
    );
  }
}

/// Bölüm başlığı (.sec-h): başlık + sağda bağlantı.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text(title, style: AppTextStyles.h3)),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action!, style: AppTextStyles.link.copyWith(fontSize: 13)),
          ),
      ],
    );
  }
}

/// Liste kabı (.lst): kenarlıklı kart, satır aralarında çizgi.
class ListBox extends StatelessWidget {
  const ListBox({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: AppColors.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Alan etiketi + içerik + ipucu/hata (.fl).
class FieldBlock extends StatelessWidget {
  const FieldBlock({
    super.key,
    required this.label,
    required this.child,
    this.hint,
    this.hintIcon,
    this.error,
    this.optional = false,
  });
  final String label;
  final Widget child;
  final String? hint;
  final IconData? hintIcon;
  final String? error;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final msg = error ?? hint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: [
              if (optional)
                TextSpan(
                  text: ' (isteğe bağlı)',
                  style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
                ),
            ],
          ),
          style: AppTextStyles.label,
        ),
        const SizedBox(height: 6),
        child,
        if (msg != null) ...[
          const SizedBox(height: 6),
          HintLine(msg, icon: error != null ? Icons.error_rounded : hintIcon, error: error != null),
        ],
      ],
    );
  }
}

class HintLine extends StatelessWidget {
  const HintLine(this.text, {super.key, this.icon, this.error = false, this.color, this.bold = false});
  final String text;
  final IconData? icon;
  final bool error;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final c = error ? AppColors.err : (color ?? AppColors.mute);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 15, color: c),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: c,
              fontWeight: error || bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kesikli yükleme kutusu (.upl).
class UploadBox extends StatelessWidget {
  const UploadBox({
    super.key,
    required this.label,
    this.icon = Icons.add_a_photo_outlined,
    this.onTap,
    this.width,
    this.height = 84,
    this.error = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final double? width;
  final double height;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedBorder(color: error ? AppColors.err : AppColors.line2, radius: 14),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 26, color: error ? AppColors.err : AppColors.secondary),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.mute),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  _DashedBorder({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorder old) => old.color != color;
}

/// Statik küçük harita (kart önizlemesi): tek pin, etkileşimsiz. Karo kapalıysa düz zemin.
class MapPreview extends ConsumerWidget {
  const MapPreview({super.key, required this.lat, required this.lng, this.height = 110, this.zoom = 15});
  final double lat;
  final double lng;
  final double height;
  final double zoom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiles = ref.watch(mapTilesEnabledProvider);
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (tiles)
            IgnorePointer(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(lat, lng),
                  initialZoom: zoom,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                ),
                children: [TileLayer(urlTemplate: AppEnv.osmTileUrl, userAgentPackageName: kUserAgentPackage)],
              ),
            )
          else
            ColoredBox(color: AppColors.muteSoft),
          const MapCenterPin(size: 38),
        ],
      ),
    );
  }
}

/// Ortadaki iğne (ucu tam merkezde).
class MapCenterPin extends StatelessWidget {
  const MapCenterPin({super.key, this.size = 46});
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Transform.translate(
          offset: Offset(0, -size * .42),
          child: Icon(
            Icons.location_on_rounded,
            size: size,
            color: AppColors.mapInk,
            shadows: const [Shadow(color: Color(0x4D000000), blurRadius: 4, offset: Offset(0, 3))],
          ),
        ),
      ),
    );
  }
}

/// "Kamerayla çek" / "Galeriden seç" sheet'i + seçici. İzin reddinde Snackbar.
Future<String?> pickPhoto(BuildContext context, WidgetRef ref, {String? title}) async {
  final source = await showAppSheet<ImageSource>(
    context,
    title: title ?? 'Fotoğraf ekle',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppListTile(
          leading: Icons.photo_camera_outlined,
          title: 'Kamerayla çek',
          showChevron: false,
          onTap: () => Navigator.of(context, rootNavigator: true).pop(ImageSource.camera),
        ),
        AppListTile(
          leading: Icons.photo_library_outlined,
          title: 'Galeriden seç',
          showChevron: false,
          onTap: () => Navigator.of(context, rootNavigator: true).pop(ImageSource.gallery),
        ),
      ],
    ),
  );
  if (source == null) return null;
  try {
    final path = await ref.read(photoPickerProvider).pick(source);
    if (path == null) return null;
    final size = _fileSize(path);
    if (size > 10 * 1024 * 1024) {
      AppSnack.show('Fotoğraf çok büyük, en fazla 10 MB.');
      return null;
    }
    return path;
  } on PlatformException {
    AppSnack.show('Fotoğraf eklemek için kamera izni gerekli.');
    return null;
  }
}

int _fileSize(String path) {
  try {
    return File(path).statSync().size;
  } catch (_) {
    return 0;
  }
}

/// `1.000` / `23,5` gibi girişi sayıya çevirir.
double? parseMoney(String text) {
  final t = text.trim().replaceAll('.', '').replaceAll(' ', '').replaceAll(',', '.');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

/// Sayıyı form alanı için yazar: 500 → "500", 23.5 → "23,5".
String moneyInput(num? v) {
  if (v == null) return '';
  if (v == v.roundToDouble()) return '${v.round()}';
  return v.toStringAsFixed(2).replaceAll('.', ',');
}

/// Kaydırılan bir listenin içinde kullanılabilen satır iskeletleri (SkeletonList kendi ListView'ını kurar).
class SkeletonRows extends StatelessWidget {
  const SkeletonRows({super.key, this.count = 4, this.itemHeight = 76});
  final int count;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Skeleton(height: itemHeight, radius: AppRadius.card),
        ],
      ],
    );
  }
}

/// "TR•• •••• 8901"
String maskIban(String? iban) {
  final s = (iban ?? '').replaceAll(' ', '');
  if (s.length < 4) return '—';
  return 'TR•• •••• ${s.substring(s.length - 4)}';
}

/// Tembel listede `.lst` görünümü: ilk/son öğe köşeli kart parçası, aralarda çizgi.
class BoxedListItem extends StatelessWidget {
  const BoxedListItem({super.key, required this.first, required this.last, required this.child});
  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(AppRadius.card);
    final side = BorderSide(color: AppColors.line);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: first ? r : Radius.zero, bottom: last ? r : Radius.zero),
        border: Border(left: side, right: side, top: side, bottom: last ? side : BorderSide.none),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Liste sonuna yaklaşınca [onLoadMore] (sağlayıcı aynı anda tek istek atar).
bool loadMoreOnScroll(ScrollNotification n, VoidCallback onLoadMore) {
  if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 400) onLoadMore();
  return false;
}
