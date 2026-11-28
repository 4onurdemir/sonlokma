import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/discover_providers.dart';
import 'discover_top_bar.dart';

/// M2.a Filtre sheet'i. [routeMode] (M3): uzaklık gizli, süzgeç `routeFiltersProvider`'a yazılır.
/// X / aşağı kaydırma değişikliği uygulamaz; "Uygula" uygular.
Future<void> showFilterSheet(BuildContext context, WidgetRef ref, {bool routeMode = false}) async {
  final current = routeMode ? ref.read(routeFiltersProvider) : ref.read(discoverFiltersProvider);
  final hasLocation = ref.read(discoverOriginProvider).value != null;
  final result = await showModalBottomSheet<DiscoverFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    // Klavye açılınca sheet yukarı çekilir; alttaki "Uygula" klavyenin altında kalmaz.
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: .9,
        minChildSize: .5,
        maxChildSize: 1,
        builder: (context, scroll) =>
            FilterSheet(initial: current, hasLocation: hasLocation, routeMode: routeMode, scrollController: scroll),
      ),
    ),
  );
  if (result == null) return;
  if (routeMode) {
    ref.read(routeFiltersProvider.notifier).set(result);
  } else {
    ref.read(discoverFiltersProvider.notifier).set(result);
  }
}

class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({
    super.key,
    required this.initial,
    required this.hasLocation,
    this.routeMode = false,
    this.scrollController,
  });

  final DiscoverFilters initial;
  final bool hasLocation;
  final bool routeMode;
  final ScrollController? scrollController;

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  late DiscoverFilters _draft = widget.initial;
  late DiscoverFilters _countKey = widget.initial; // sayım isteği: 400 ms debounce, sürüklemede yok
  Timer? _countDebounce;
  final _min = TextEditingController();
  final _max = TextEditingController();
  double? _sliderMin; // sürüklenirken canlı değer
  double? _sliderMax;
  int? _lastTotal; // yeni sayım gelene kadar eski sayı (titreme yok)

  @override
  void initState() {
    super.initState();
    _syncPriceFields();
  }

  @override
  void dispose() {
    _countDebounce?.cancel();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _syncPriceFields() {
    _min.text = _draft.minPrice == null ? '' : _draft.minPrice!.round().toString();
    _max.text = _draft.maxPrice == null ? '' : _draft.maxPrice!.round().toString();
  }

  void _update(DiscoverFilters f, {bool count = true}) {
    setState(() => _draft = f);
    if (!count) return;
    _countDebounce?.cancel();
    _countDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _countKey = _draft);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider);
    final unpriced = _countKey.copyWith(minPrice: () => null, maxPrice: () => null);
    final rangeInfo = widget.routeMode ? null : ref.watch(filterPreviewProvider(unpriced)).value;
    final preview = widget.routeMode ? null : ref.watch(filterPreviewProvider(_countKey));
    final maxBound = math.max(50.0, ((rangeInfo?.priceMax ?? 500) / 10).ceil() * 10.0);
    final lo = (_sliderMin ?? _draft.minPrice ?? 0).clamp(0.0, maxBound);
    final hi = (_sliderMax ?? _draft.maxPrice ?? maxBound).clamp(lo, maxBound);
    final total = preview?.value?.page.total ?? _lastTotal;
    _lastTotal = total;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(color: AppColors.sheetHandle, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 12, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Kapat',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
                Expanded(child: Text('Filtrele', style: AppTextStyles.h2.copyWith(fontSize: 20))),
                TextButton(
                  onPressed: () {
                    _update(
                      widget.routeMode ? DiscoverFilters(sort: _draft.sort, search: _draft.search) : _draft.cleared(),
                    );
                    _syncPriceFields();
                  },
                  child: Text('Temizle', style: AppTextStyles.link.copyWith(fontSize: 13)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: widget.scrollController,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              children: [
                if (!widget.routeMode) ...[
                  Row(
                    children: [
                      const Expanded(child: Text('Uzaklık', style: _bold)),
                      AppBadge(
                        widget.hasLocation ? _km(_draft.radiusKm) : 'Konum kapalı',
                        variant: widget.hasLocation ? BadgeVariant.accent : BadgeVariant.mute,
                      ),
                    ],
                  ),
                  Slider(
                    key: const Key('filter-radius'),
                    value: _draft.radiusKm.clamp(.5, 10),
                    min: .5,
                    max: 10,
                    divisions: 19,
                    onChanged: widget.hasLocation ? (v) => _update(_draft.copyWith(radiusKm: v), count: false) : null,
                    onChangeEnd: (v) => _update(_draft.copyWith(radiusKm: v)),
                  ),
                  if (widget.hasLocation)
                    const Row(
                      children: [
                        Expanded(child: Text('0,5 km', style: _tiny)),
                        Text('10 km', style: _tiny),
                      ],
                    )
                  else
                    const Text('Konum kapalı', style: _tiny),
                  const SizedBox(height: 20),
                ],
                const Text('Fiyat', style: _bold),
                RangeSlider(
                  values: RangeValues(lo, hi),
                  min: 0,
                  max: maxBound,
                  onChanged: (r) {
                    setState(() {
                      _sliderMin = r.start;
                      _sliderMax = r.end;
                    });
                    _min.text = r.start.round().toString();
                    _max.text = r.end.round().toString();
                  },
                  onChangeEnd: (r) {
                    _sliderMin = null;
                    _sliderMax = null;
                    _update(
                      _draft.copyWith(
                        minPrice: () => r.start <= 0 ? null : r.start.roundToDouble(),
                        maxPrice: () => r.end >= maxBound ? null : r.end.roundToDouble(),
                      ),
                    );
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: _PriceBox(
                        label: 'En az',
                        controller: _min,
                        hint: '0',
                        onChanged: (v) => _update(_draft.copyWith(minPrice: () => v)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PriceBox(
                        label: 'En çok',
                        controller: _max,
                        hint: maxBound.round().toString(),
                        onChanged: (v) => _update(_draft.copyWith(maxPrice: () => v)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('Kategori', style: _bold),
                const SizedBox(height: 8),
                cats.when(
                  data: (list) => Wrap(
                    spacing: 0,
                    runSpacing: 8,
                    children: [
                      for (final c in list)
                        DiscoverChip(
                          small: true,
                          label: c.name.replaceAll(' / ', '/'),
                          icon: _draft.categoryIds.contains(c.id) ? Icons.check_rounded : null,
                          selected: _draft.categoryIds.contains(c.id),
                          onTap: () {
                            final s = {..._draft.categoryIds};
                            s.contains(c.id) ? s.remove(c.id) : s.add(c.id);
                            _update(_draft.copyWith(categoryIds: s));
                          },
                        ),
                    ],
                  ),
                  loading: () => const Skeleton(height: 30),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(categoriesProvider),
                    child: const Text('Kategoriler yüklenemedi · Tekrar dene'),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('İlan tipi', style: _bold),
                const SizedBox(height: 8),
                LightSegment<String?>(
                  value: _draft.type,
                  options: const {null: 'Hepsi', 'product': 'Belli ürün', 'surprise': 'Sürpriz paket'},
                  onChanged: (v) => _update(_draft.copyWith(type: () => v)),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Kabını getir indirimi', style: _bold),
                          Text('Sadece kabını getir indirimi olanlar', style: AppTextStyles.caption),
                        ],
                      ),
                    ),
                    Switch(
                      value: _draft.containerDiscountOnly,
                      onChanged: (v) => _update(_draft.copyWith(containerDiscountOnly: v)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + safeBottom),
            child: AppButton(
              key: const Key('filter-apply'),
              label: total == null ? 'Uygula' : 'Uygula ($total ilan)',
              onPressed: () => Navigator.of(context).pop(_draft),
            ),
          ),
        ],
      ),
    );
  }

  static String _km(double v) => '${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1).replaceAll('.', ',')} km';
}

const _bold = TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink);
const _tiny = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mute);

class _PriceBox extends StatelessWidget {
  const _PriceBox({required this.label, required this.controller, required this.hint, required this.onChanged});
  final String label;
  final TextEditingController controller;
  final String hint;
  final ValueChanged<double?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        textAlign: TextAlign.end,
        style: AppTextStyles.body,
        onChanged: (s) => onChanged(s.isEmpty ? null : double.tryParse(s)),
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: Align(widthFactor: 1, child: Text(label, style: AppTextStyles.caption)),
          ),
          suffixText: ' TL',
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      ),
    );
  }
}

/// Açık zeminli segment (tasarım `.seg`).
class LightSegment<T> extends StatelessWidget {
  const LightSegment({super.key, required this.value, required this.options, required this.onChanged});
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: AppColors.segmentBg, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        children: [
          for (final e in options.entries)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(e.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  decoration: BoxDecoration(
                    color: e.key == value ? AppColors.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: e.key == value
                        ? const [BoxShadow(color: Color(0x242A1812), blurRadius: 3, offset: Offset(0, 1))]
                        : null,
                  ),
                  child: Text(
                    e.value,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: e.key == value ? AppColors.primary : AppColors.mute,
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

// ---------------- M2.b Sıralama ----------------

/// Ekrandaki sonuç satırı için sıralama adı ("Uzaklığa göre").
String sortLabel(String sort) => switch (sort) {
  'distance' => 'Uzaklığa göre',
  'price_asc' => 'Fiyata göre (artan)',
  'price_desc' => 'Fiyata göre (azalan)',
  _ => 'En yeni',
};

/// M2.b: tek seçim; seçince kapanır, liste yeniden sıralanır. Konumsuz modda "Uzaklık" pasif.
Future<void> showSortSheet(BuildContext context, WidgetRef ref) async {
  final current = ref.read(discoverFiltersProvider).sort;
  final hasLocation = ref.read(discoverOriginProvider).value != null;
  final picked = await showAppSheet<String>(
    context,
    title: 'Sırala',
    showClose: false,
    child: Column(
      children: [
        _SortRow(
          label: 'Uzaklık (en yakın)',
          icon: Icons.near_me_rounded,
          value: 'distance',
          selected: current == 'distance' && hasLocation,
          enabled: hasLocation,
        ),
        const Divider(height: 1, color: AppColors.line),
        _SortRow(
          label: 'Fiyat (artan)',
          icon: Icons.trending_up_rounded,
          value: 'price_asc',
          selected: current == 'price_asc',
        ),
        const Divider(height: 1, color: AppColors.line),
        _SortRow(
          label: 'Fiyat (azalan)',
          icon: Icons.trending_down_rounded,
          value: 'price_desc',
          selected: current == 'price_desc',
        ),
      ],
    ),
  );
  if (picked != null) ref.read(discoverFiltersProvider.notifier).setSort(picked);
}

class _SortRow extends StatelessWidget {
  const _SortRow({
    required this.label,
    required this.icon,
    required this.value,
    required this.selected,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final String value;
  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: InkWell(
        onTap: enabled ? () => Navigator.of(context).pop(value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              RadioDot(selected: selected),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Icon(icon, color: selected ? AppColors.primary : AppColors.mute),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tasarım `.rd`.
class RadioDot extends StatelessWidget {
  const RadioDot({super.key, required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? AppColors.primary : AppColors.checkboxBorder, width: 2),
      ),
      alignment: Alignment.center,
      child: selected
          ? Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primary),
            )
          : null,
    );
  }
}

/// Uzaklık biçimi (M3 kartı: "Rotadan 300 m").
String routeDistanceLabel(int? m) => 'Rotadan ${Fmt.distance(m)}';
