import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Analitik/vitrin ekranlarının ortak parçaları (M10, M11, M11.c, E8): segment, sayı kartı, çubuk grafik,
/// yüzde çubuğu, işletme logosu. Grafikler paketsiz.

/// Tasarım .seg (açık) / .seg.dk (koyu başlık içinde).
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.dark = false,
    this.compact = false,
    this.background,
  });

  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool dark;
  final bool compact;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: background ?? (dark ? Colors.white.withValues(alpha: .12) : AppColors.segmentBg),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          for (final (v, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == value,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => v == value ? null : onChanged(v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: EdgeInsets.symmetric(vertical: compact ? 5 : 8, horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == value ? (dark ? AppColors.accent : AppColors.surface) : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: v == value && !dark && background == null
                          ? const [BoxShadow(color: Color(0x242A1812), blurRadius: 3, offset: Offset(0, 1))]
                          : null,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppFonts.text,
                        fontWeight: FontWeight.w700,
                        fontSize: compact ? 12 : 13,
                        color: v == value
                            ? (dark ? AppColors.onAccent : AppColors.primary)
                            : (dark || background != null ? Colors.white.withValues(alpha: .85) : AppColors.mute),
                      ),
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

/// Tasarım .stat: küçük başlık + büyük sayı (+ alt not). [highlight] → bakır yumuşak zemin.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.note,
    this.highlight = false,
    this.valueSize,
  });

  final String label;
  final String value;
  final String? note;
  final bool highlight;
  final double? valueSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight ? AppColors.secondarySoft : AppColors.surface,
        border: Border.all(color: highlight ? const Color(0xFFE6CDB8) : AppColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.mute),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontWeight: FontWeight.w800,
              fontSize: valueSize ?? 21,
              height: valueSize == null ? 1.15 : 1.25,
              letterSpacing: -0.2,
              color: highlight ? AppColors.secondary : AppColors.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 2),
            Text(note!, style: const TextStyle(fontSize: 11, color: AppColors.mute)),
          ],
        ],
      ),
    );
  }
}

/// İki sütunlu sayı kartı ızgarası (.g2).
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 10));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: children[i]),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class BarDatum {
  const BarDatum(this.label, this.value, {this.valueLabel});
  final String label;
  final num value;
  final String? valueLabel;
}

/// Tasarım .bars: üstte değer, altta etiket; [highlightIndex] koyu (varsayılan son çubuk).
class SimpleBarChart extends StatelessWidget {
  const SimpleBarChart({super.key, required this.data, this.height = 120, this.highlightIndex});

  final List<BarDatum> data;
  final double height;
  final int? highlightIndex;

  @override
  Widget build(BuildContext context) {
    final max = data.fold<num>(0, (m, d) => d.value > m ? d.value : m);
    final hi = highlightIndex ?? data.length - 1;
    return RepaintBoundary(
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < data.length; i++) ...[
              if (i > 0) SizedBox(width: data.length > 8 ? 4 : 8),
              Expanded(
                child: _Bar(datum: data[i], ratio: max <= 0 ? 0 : data[i].value / max, highlight: i == hi),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.datum, required this.ratio, required this.highlight});
  final BarDatum datum;
  final double ratio;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      color: highlight ? AppColors.primary : AppColors.mute,
    );
    return LayoutBuilder(
      builder: (context, c) {
        // değer + etiket satırları ~2×15 px + boşluklar.
        final barMax = (c.maxHeight - 38).clamp(0, double.infinity).toDouble();
        final barH = datum.value <= 0 ? 2.0 : (barMax * ratio).clamp(4, barMax).toDouble();
        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            FittedBox(child: Text(datum.valueLabel ?? '${datum.value}', style: style)),
            const SizedBox(height: 4),
            Container(
              height: barH,
              decoration: BoxDecoration(
                color: highlight ? AppColors.primary : AppColors.accent,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6), bottom: Radius.circular(3)),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(child: Text(datum.label, style: style)),
          ],
        );
      },
    );
  }
}

/// Tasarım .meter: başlık + yüzde, altında ince çubuk.
class MeterRow extends StatelessWidget {
  const MeterRow({super.key, required this.label, required this.percent});
  final String label;
  final num percent;

  @override
  Widget build(BuildContext context) {
    final p = (percent / 100).clamp(0, 1).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink),
              ),
            ),
            Text(
              '${percent.round()}%',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 8,
            color: const Color(0xFFEDE0D3),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: p,
              child: Container(
                decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tasarım .logo: yuvarlak işletme logosu; görsel yoksa baş harfler.
class BusinessLogo extends StatelessWidget {
  const BusinessLogo({super.key, required this.name, this.url, this.size = 36});
  final String name;
  final String? url;
  final double size;

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    final second = parts.length > 1 ? parts[1].characters.first : '';
    return '$first$second'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initials(name),
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontWeight: FontWeight.w800,
          fontSize: size * .33,
          color: AppColors.primary,
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFCEDE3),
        border: Border.all(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url!.isEmpty
          ? fallback
          : CachedNetworkImage(
              imageUrl: url!,
              fit: BoxFit.cover,
              memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
              placeholder: (_, _) => fallback,
              errorWidget: (_, _, _) => fallback,
            ),
    );
  }
}

/// Bölüm başlığı (.sec-h): solda kalın başlık, sağda küçük not.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
        ),
        if (trailing != null) Text(trailing!, style: const TextStyle(fontSize: 11, color: AppColors.mute)),
      ],
    );
  }
}
