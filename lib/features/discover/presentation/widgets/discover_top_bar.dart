import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../providers/discover_providers.dart';
import 'discover_sheets.dart';

enum DiscoverView { map, list }

/// Keşfet ortak üst çubuğu (M1 ve M2 aynı): konum satırı, arama, Harita | Liste, hızlı chip'ler,
/// (liste) aktif filtre satırı, konumsuz modda "Konum kapalı" şeridi.
class DiscoverTopBar extends ConsumerStatefulWidget {
  const DiscoverTopBar({super.key, required this.view});
  final DiscoverView view;

  @override
  ConsumerState<DiscoverTopBar> createState() => _DiscoverTopBarState();
}

class _DiscoverTopBarState extends ConsumerState<DiscoverTopBar> {
  late final TextEditingController _search = TextEditingController(text: ref.read(discoverFiltersProvider).search);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _switchTo(DiscoverView v) {
    if (v == widget.view) return;
    context.go(v == DiscoverView.map ? AppRoutes.discover : AppRoutes.discoverList);
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(discoverFiltersProvider);
    final origin = ref.watch(discoverOriginProvider);
    final place = ref.watch(discoverPlaceNameProvider);
    final notifier = ref.read(discoverFiltersProvider.notifier);
    final hasLocation = origin.value != null;
    final locationKnown = origin.hasValue;
    final count = filters.activeCount;
    ref.listen(discoverFiltersProvider.select((f) => f.search), (_, s) {
      if ((s ?? '') != _search.text) _search.text = s ?? '';
    });

    final placeText = !locationKnown
        ? 'Konum alınıyor…'
        : hasLocation
        ? (place.value ?? 'Konum açık')
        : null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.primary,
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 2, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: () => refreshDiscoverLocation(ref),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          hasLocation || !locationKnown ? Icons.location_on_rounded : Icons.location_off_rounded,
                          size: 19,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text.rich(
                            placeText == null
                                ? const TextSpan(
                                    text: 'Konum kapalı',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                                  )
                                : TextSpan(
                                    text: 'Konumun: ',
                                    children: [
                                      TextSpan(
                                        text: placeText,
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                                      ),
                                    ],
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: .82),
                            ),
                          ),
                        ),
                        const Icon(Icons.expand_more_rounded, size: 18, color: Colors.white),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 44,
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: notifier.setSearch,
                    style: AppTextStyles.body,
                    decoration: InputDecoration(
                      hintText: 'Ürün ya da esnaf ara',
                      hintStyle: const TextStyle(
                        color: AppColors.placeholder,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.mute),
                      suffixIcon: filters.search == null
                          ? null
                          : IconButton(
                              tooltip: 'Aramayı temizle',
                              icon: const Icon(Icons.close_rounded, color: AppColors.mute, size: 20),
                              onPressed: () {
                                _search.clear();
                                notifier.setSearch(null);
                              },
                            ),
                      filled: true,
                      fillColor: AppColors.surface,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _DarkSegment(view: widget.view, onChanged: _switchTo),
              ],
            ),
          ),
          if (locationKnown && !hasLocation) const _NoLocationBanner(),
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(0, 10, 0, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      DiscoverChip(
                        key: const Key('chip-filter'),
                        label: 'Filtrele',
                        icon: Icons.tune_rounded,
                        selected: count > 0,
                        count: count,
                        onTap: () => showFilterSheet(context, ref),
                      ),
                      if (widget.view == DiscoverView.list)
                        DiscoverChip(
                          key: const Key('chip-sort'),
                          label: 'Sırala',
                          icon: Icons.swap_vert_rounded,
                          onTap: () => showSortSheet(context, ref),
                        ),
                      DiscoverChip(
                        label: 'Eve dönüş',
                        icon: Icons.route_rounded,
                        onTap: () => context.push(AppRoutes.goingHome),
                      ),
                      DiscoverChip(
                        label: 'Sürpriz paket',
                        selected: filters.type == 'surprise',
                        onTap: notifier.toggleSurprise,
                      ),
                      DiscoverChip(
                        label: 'Kabını getir',
                        selected: filters.containerDiscountOnly,
                        onTap: notifier.toggleContainer,
                      ),
                    ],
                  ),
                ),
                if (widget.view == DiscoverView.list && count > 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: GestureDetector(
                      onTap: notifier.clear,
                      child: Text.rich(
                        TextSpan(
                          text: '$count filtre açık · ',
                          children: const [
                            TextSpan(
                              text: 'Temizle',
                              style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                        style: const TextStyle(fontSize: 12, color: AppColors.mute, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkSegment extends StatelessWidget {
  const _DarkSegment({required this.view, required this.onChanged});
  final DiscoverView view;
  final ValueChanged<DiscoverView> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget part(DiscoverView v, IconData icon, String label) {
      final on = v == view;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(v),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: on ? AppColors.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: on ? AppColors.onAccent : Colors.white.withValues(alpha: .8)),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: on ? AppColors.onAccent : Colors.white.withValues(alpha: .8),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          part(DiscoverView.map, Icons.map_outlined, 'Harita'),
          part(DiscoverView.list, Icons.view_agenda_outlined, 'Liste'),
        ],
      ),
    );
  }
}

/// O5 konumsuz mod şeridi: "Konum kapalı. Uzaklıklar gösterilmiyor." + "Aç" (→ O5).
class _NoLocationBanner extends StatelessWidget {
  const _NoLocationBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.snack,
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Row(
        children: [
          const Icon(Icons.location_off_rounded, size: 16, color: AppColors.accent),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Konum kapalı. Uzaklıklar gösterilmiyor.',
              style: TextStyle(color: AppColors.snackText, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: () => context.push(AppRoutes.locationPermission),
            style: TextButton.styleFrom(foregroundColor: AppColors.accent, visualDensity: VisualDensity.compact),
            child: const Text('Aç', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

/// Tasarım `.chp`: kenarlı chip; seçili hâlde latte zemin, isteğe bağlı sayı rozeti.
class DiscoverChip extends StatelessWidget {
  const DiscoverChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.count = 0,
    this.small = false,
    this.onTap,
    this.margin = const EdgeInsets.only(right: 8),
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final int count;
  final bool small;
  final VoidCallback? onTap;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Material(
        color: selected ? AppColors.accentSoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: BorderSide(color: selected ? AppColors.accent : AppColors.line2, width: 1.3),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Container(
            height: small ? 30 : 34,
            padding: EdgeInsets.symmetric(horizontal: small ? 10 : 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: 18, color: AppColors.primary), const SizedBox(width: 6)],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: small ? 12.5 : 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.primary : AppColors.ink,
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(9)),
                    child: Text(
                      '$count',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
