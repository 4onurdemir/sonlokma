import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../profile/presentation/screens/m11b_adres_form_screen.dart' show addressNewRoute;
import '../../../profile/providers/profile_providers.dart';
import '../../providers/discover_providers.dart';
import 'map_widgets.dart';

/// Kayıtlı adresten eve dönüş noktası.
RoutePoint routePointFromAddress(Address a) {
  final isHome = a.label.value == 'home';
  return RoutePoint(
    kind: isHome ? RoutePointKind.home : RoutePointKind.work,
    title: a.title.isNotEmpty ? a.title : (isHome ? 'Ev' : 'İş'),
    subtitle: a.addressText,
    point: LatLng(a.lat, a.lng),
  );
}

Address? addressOf(List<Address> list, String label) => list.where((a) => a.label.value == label).firstOrNull;

/// M3.a Nokta seç sheet'i: tek dokunuşla seçilir ve kapanır. [isFrom] → "Nereden?", değilse "Nereye?".
/// [title] verilirse başlık odur (Keşfet konum başlığı: "Konum seç").
Future<RoutePoint?> showRoutePointSheet(
  BuildContext context, {
  required bool isFrom,
  RoutePoint? current,
  String? title,
}) {
  return showAppSheet<RoutePoint>(
    context,
    title: title ?? (isFrom ? 'Nereden?' : 'Nereye?'),
    showClose: false,
    child: _RoutePointOptions(current: current),
  );
}

class _RoutePointOptions extends ConsumerWidget {
  const _RoutePointOptions({this.current});
  final RoutePoint? current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // "Şu anki konumum" her zaman cihaz konumudur (Keşfet merkezi elle değiştirilmiş olabilir).
    final hasPickedCenter = ref.watch(discoverCenterProvider.select((c) => c != null));
    final origin = hasPickedCenter
        ? ref.watch(deviceOriginProvider.select((a) => a.value))
        : ref.watch(discoverOriginProvider.select((a) => a.value));
    final place = hasPickedCenter ? null : ref.watch(discoverPlaceNameProvider.select((a) => a.value));
    final addresses = ref.watch(addressesProvider.select((a) => a.value)) ?? const <Address>[];
    final home = addressOf(addresses, 'home');
    final work = addressOf(addresses, 'work');

    return Column(
      children: [
        _OptionRow(
          icon: Icons.my_location_rounded,
          iconColor: AppColors.user,
          title: 'Şu anki konumum',
          subtitle: origin == null ? 'Konum kapalı' : (place ?? 'Konum açık'),
          selected: current?.kind == RoutePointKind.current,
          trailing: origin == null
              ? TextButton(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    router.push(AppRoutes.locationPermission);
                  },
                  child: const Text('Konumu aç'),
                )
              : null,
          enabled: origin != null,
          onTap: () => Navigator.of(
            context,
          ).pop(RoutePoint(kind: RoutePointKind.current, title: 'Şu anki konumum', subtitle: place, point: origin!)),
        ),
        _SavedAddressRow(
          address: home,
          label: 'Ev',
          icon: Icons.home_rounded,
          kind: RoutePointKind.home,
          current: current,
        ),
        _SavedAddressRow(
          address: work,
          label: 'İş',
          icon: Icons.work_outline_rounded,
          kind: RoutePointKind.work,
          current: current,
        ),
        _OptionRow(
          icon: Icons.pin_drop_outlined,
          title: 'Haritadan seç',
          subtitle: 'Haritayı kaydırıp bir nokta seç',
          trailing: Icon(Icons.chevron_right_rounded, color: AppColors.chevron),
          onTap: () async {
            final nav = Navigator.of(context);
            final picked = await nav.push<LatLng>(
              MaterialPageRoute(
                fullscreenDialog: true,
                builder: (_) => MapPointPickerPage(initial: current?.point ?? origin),
              ),
            );
            if (picked != null) {
              nav.pop(RoutePoint(kind: RoutePointKind.map, title: 'Haritadan seçilen nokta', point: picked));
            }
          },
        ),
      ],
    );
  }
}

/// Kayıtlı Ev/İş satırı; kayıtlı değilse "… adresi ekle" (→ M11.b).
class _SavedAddressRow extends StatelessWidget {
  const _SavedAddressRow({
    required this.address,
    required this.label,
    required this.icon,
    required this.kind,
    this.current,
  });

  final Address? address;
  final String label;
  final IconData icon;
  final RoutePointKind kind;
  final RoutePoint? current;

  @override
  Widget build(BuildContext context) {
    final a = address;
    if (a == null) {
      return _OptionRow(
        icon: icon,
        title: label,
        subtitle: '$label adresi ekle',
        trailing: Icon(Icons.add_rounded, color: AppColors.secondary),
        onTap: () {
          final router = GoRouter.of(context);
          Navigator.of(context).pop();
          router.push(addressNewRoute(kind == RoutePointKind.home ? AddressLabels.home : AddressLabels.work));
        },
      );
    }
    return _OptionRow(
      icon: icon,
      title: label,
      subtitle: a.addressText,
      selected: current?.kind == kind,
      onTap: () => Navigator.of(context).pop(routePointFromAddress(a)),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.iconColor,
    this.selected = false,
    this.enabled = true,
    this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final Color? iconColor; // varsayılan: heading
  final String title;
  final String? subtitle;
  final bool selected;
  final bool enabled;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            Icon(icon, color: enabled ? (iconColor ?? AppColors.heading) : AppColors.disabledFg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: enabled ? AppColors.ink : AppColors.disabledFg,
                    ),
                  ),
                  if (subtitle != null) Text(subtitle!, style: AppTextStyles.caption),
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (selected)
              Icon(Icons.check_circle_rounded, color: AppColors.heading),
          ],
        ),
      ),
    );
  }
}

/// "Haritadan seç" tam ekran modalı: ortada sabit iğne, altta "Bu noktayı seç".
class MapPointPickerPage extends ConsumerStatefulWidget {
  const MapPointPickerPage({super.key, this.initial});
  final LatLng? initial;

  @override
  ConsumerState<MapPointPickerPage> createState() => _MapPointPickerPageState();
}

class _MapPointPickerPageState extends ConsumerState<MapPointPickerPage> {
  late LatLng _center = widget.initial ?? const LatLng(kDefaultCenterLat, kDefaultCenterLng);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Haritadan seç')),
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _center,
                initialZoom: 15,
                backgroundColor: AppColors.segmentBg,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                onPositionChanged: (camera, _) => _center = camera.center,
              ),
              children: const [DiscoverTileLayer()],
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: Icon(Icons.location_on_rounded, size: 44, color: AppColors.heading),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16 + MediaQuery.paddingOf(context).bottom,
            child: AppButton(label: 'Bu noktayı seç', onPressed: () => Navigator.of(context).pop(_center)),
          ),
        ],
      ),
    );
  }
}
