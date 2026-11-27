import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/env.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../discover/data/discover_repository.dart' show kDefaultCenterLat, kDefaultCenterLng;
import '../../providers/profile_providers.dart';

/// Yeni adres rotası; [label] (`home`|`work`) verilirse tür seçili açılır: `/adres/yeni?tur=work`.
String addressNewRoute([String? label]) =>
    Uri(path: AppRoutes.addressNew, queryParameters: label == null ? null : {'tur': label}).toString();

/// M11.b · Adres ekle / düzenle: tam ekran harita, ortada sabit iğne, harita kaydırılır.
/// Tasarım: mobil-ekranlar.html #m11b.
class M11bAdresFormScreen extends ConsumerStatefulWidget {
  const M11bAdresFormScreen({super.key, this.addressId, this.initialLabel});
  final String? addressId;

  /// Rota `?tur=` yerine doğrudan verilebilir (test, gömülü kullanım).
  final String? initialLabel;

  @override
  ConsumerState<M11bAdresFormScreen> createState() => _M11bAdresFormScreenState();
}

class _M11bAdresFormScreenState extends ConsumerState<M11bAdresFormScreen> {
  final _map = MapController();
  bool _mapReady = false;
  bool _started = false;
  bool _presetLabel = false;

  String? _label;
  LatLng _center = const LatLng(kDefaultCenterLat, kDefaultCenterLng);

  /// Nokta gerçekten seçildi mi (kayıtlı adres, alınan konum ya da elle kaydırma). Varsayılan merkez kaydedilmez.
  bool _picked = false;
  String? _addressText;
  bool _geocoding = false;
  bool _saving = false;
  bool _loadingAddress = false;
  Map<String, String> _errors = const {};
  Timer? _debounce;
  int _geoSeq = 0;
  CancelToken? _geoCancel;

  bool get _isEdit => widget.addressId != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final fromRoute = widget.initialLabel ?? _routeLabel();
    if (fromRoute == AddressLabels.home || fromRoute == AddressLabels.work) {
      _label = fromRoute;
      _presetLabel = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_isEdit) {
        _loadExisting();
      } else {
        _geocode();
        _useCurrentLocation(silent: true);
      }
    });
  }

  String? _routeLabel() {
    try {
      return GoRouterState.of(context).uri.queryParameters['tur'];
    } catch (_) {
      return null; // router dışında (test) açıldı
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _geoCancel?.cancel();
    _map.dispose();
    super.dispose();
  }

  Future<void> _loadExisting() async {
    setState(() => _loadingAddress = true);
    try {
      final list = await ref.read(addressesProvider.future);
      final a = list.where((x) => x.id == widget.addressId).firstOrNull;
      if (!mounted) return;
      if (a == null) {
        AppSnack.show('Aradığınız kayıt bulunamadı.');
        return;
      }
      setState(() {
        _label = a.label.value;
        _presetLabel = true;
        _center = LatLng(a.lat, a.lng);
        _picked = true;
        _addressText = a.addressText;
      });
      _moveTo(_center);
      if (a.addressText == null || a.addressText!.isEmpty) _geocode();
    } on ApiException catch (e) {
      AppSnack.show(e.message);
    } finally {
      if (mounted) setState(() => _loadingAddress = false);
    }
  }

  Future<void> _useCurrentLocation({bool silent = false}) async {
    try {
      final service = ref.read(locationServiceProvider);
      if (!silent) await service.request();
      final pos = await ref.read(currentPositionProvider.future);
      if (!mounted) return;
      if (pos == null) {
        if (!silent) AppSnack.show('Konumuna ulaşılamadı. Haritayı kaydırarak nokta seç.');
        return;
      }
      if (!silent) ref.invalidate(currentPositionProvider);
      _center = LatLng(pos.latitude, pos.longitude);
      _picked = true;
      _moveTo(_center);
      _geocode();
    } catch (_) {
      if (!silent) AppSnack.show('Konumuna ulaşılamadı. Haritayı kaydırarak nokta seç.');
    }
  }

  void _moveTo(LatLng p) {
    if (_mapReady) _map.move(p, 16.5);
  }

  void _onMoved(MapCamera camera, bool hasGesture) {
    _center = camera.center;
    if (!hasGesture) return;
    _picked = true;
    _debounce?.cancel();
    setState(() => _geocoding = true);
    _debounce = Timer(const Duration(milliseconds: 700), _geocode);
  }

  Future<void> _geocode() async {
    final seq = ++_geoSeq;
    _geoCancel?.cancel();
    final cancel = _geoCancel = CancelToken();
    setState(() => _geocoding = true);
    final text = await ref
        .read(reverseGeocoderProvider)
        .lookup(_center.latitude, _center.longitude, cancelToken: cancel);
    if (!mounted || seq != _geoSeq) return;
    setState(() {
      _addressText = text;
      _geocoding = false;
    });
  }

  Future<void> _save() async {
    if (_label == null) {
      setState(() => _errors = {'label': 'Adres türünü seç.'});
      return;
    }
    if (!_picked) {
      AppSnack.show('Haritayı kaydırarak adresinin yerini seç.');
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final name = AddressLabels.name(_label!);
    final input = AddressInput(
      label: _label!,
      lat: double.parse(_center.latitude.toStringAsFixed(7)),
      lng: double.parse(_center.longitude.toStringAsFixed(7)),
      title: _isEdit ? null : name, // düzenlemede sunucudaki başlık korunur (PATCH alanları isteğe bağlı)
      addressText: _addressText,
    );
    final repo = ref.read(profileRepositoryProvider);
    try {
      if (_isEdit) {
        await repo.updateAddress(widget.addressId!, input);
      } else {
        await repo.addAddress(input);
      }
      ref.invalidate(addressesProvider);
      AppSnack.show('$name adresin kaydedildi.');
      if (!mounted) return;
      context.canPop() ? context.pop(true) : context.go(AppRoutes.addresses);
    } on ApiException catch (e) {
      if (e.code == 'address_exists') {
        AppSnack.show(e.message);
        await _openExisting(_label!);
      } else if (e.fieldErrors.isNotEmpty) {
        setState(() => _errors = e.fieldErrors);
        if (e.field('lat') != null) AppSnack.show(e.field('lat')!);
      } else {
        AppSnack.show(e.message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// 409 address_exists → mevcut adresin düzenleme ekranı.
  Future<void> _openExisting(String label) async {
    try {
      ref.invalidate(addressesProvider);
      final list = await ref.read(addressesProvider.future);
      final existing = list.where((a) => a.label.value == label).firstOrNull;
      if (existing != null && mounted) context.pushReplacement(AppRoutes.addressEdit(existing.id));
    } on ApiException {
      // mesaj zaten gösterildi
    }
  }

  String get _title => switch (_label) {
    AddressLabels.home => 'Ev adresi',
    AddressLabels.work => 'İş adresi',
    _ => 'Adres seç',
  };

  @override
  Widget build(BuildContext context) {
    final tiles = ref.watch(mapTilesEnabledProvider);
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: AppColors.muteSoft,
                child: FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: 16.5,
                    minZoom: 5,
                    maxZoom: 19,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                    onMapReady: () {
                      _mapReady = true;
                      _moveTo(_center);
                    },
                    onPositionChanged: _onMoved,
                  ),
                  children: [
                    if (tiles) TileLayer(urlTemplate: AppEnv.osmTileUrl, userAgentPackageName: 'dev.onurdemir.gunsonu'),
                  ],
                ),
              ),
            ),
            // Ortada sabit iğne: ucu harita merkezinde.
            IgnorePointer(
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 14,
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.ink.withValues(alpha: .3),
                        borderRadius: const BorderRadius.all(Radius.elliptical(7, 3)),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -24),
                      child: const Icon(
                        Icons.location_on_rounded,
                        size: 52,
                        color: AppColors.primary,
                        shadows: [Shadow(color: Color(0x4D000000), blurRadius: 6, offset: Offset(0, 4))],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              top: top + 8,
              child: Row(
                children: [
                  _RoundButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Geri',
                    onTap: () => context.canPop() ? context.pop() : context.go(AppRoutes.addresses),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        boxShadow: const [BoxShadow(color: Color(0x332A1812), blurRadius: 8, offset: Offset(0, 2))],
                      ),
                      child: Text(_title, style: AppTextStyles.h3),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 14, bottom: 14),
                    child: Material(
                      color: AppColors.surface,
                      elevation: 4,
                      shadowColor: const Color(0x662A1812),
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _useCurrentLocation(),
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Tooltip(
                            message: 'Konumumu kullan',
                            child: Icon(Icons.my_location_rounded, color: AppColors.primary),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _AddressPanel(
                    showLabelPicker: !_presetLabel,
                    label: _label,
                    labelError: _errors['label'],
                    geocoding: _geocoding,
                    addressText: _addressText,
                    center: _center,
                    saving: _saving,
                    onLabel: (l) => setState(() {
                      _label = l;
                      _errors = const {};
                    }),
                    onSave: _loadingAddress ? null : _save,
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

/// Alt panel: (gerekirse) tür seçimi, seçilen noktanın adres özeti, Kaydet.
class _AddressPanel extends StatelessWidget {
  const _AddressPanel({
    required this.showLabelPicker,
    required this.label,
    required this.labelError,
    required this.geocoding,
    required this.addressText,
    required this.center,
    required this.saving,
    required this.onLabel,
    required this.onSave,
  });

  final bool showLabelPicker;
  final String? label;
  final String? labelError;
  final bool geocoding;
  final String? addressText;
  final LatLng center;
  final bool saving;
  final ValueChanged<String> onLabel;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final parts = addressText?.split(', ') ?? const <String>[];
    final headline = geocoding ? 'Adres aranıyor…' : (parts.isEmpty ? 'Seçilen konum' : parts.first);
    final detail = geocoding
        ? ' '
        : (parts.length > 1
              ? parts.skip(1).join(', ')
              : '${center.latitude.toStringAsFixed(5)}, ${center.longitude.toStringAsFixed(5)}');
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        boxShadow: [BoxShadow(color: Color(0x332A1812), blurRadius: 30, offset: Offset(0, -10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLabelPicker) ...[
            Row(
              children: [
                for (final l in [AddressLabels.home, AddressLabels.work]) ...[
                  if (l == AddressLabels.work) const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(AddressLabels.name(l)),
                    avatar: Icon(l == AddressLabels.home ? Icons.home_rounded : Icons.work_rounded, size: 18),
                    selected: label == l,
                    onSelected: (_) => onLabel(l),
                  ),
                ],
              ],
            ),
            if (labelError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  labelError!,
                  style: const TextStyle(color: AppColors.err, fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ),
            const SizedBox(height: 12),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.place_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(headline, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                    Text(detail, style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppButton(label: 'Kaydet', loading: saving, onPressed: onSave),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap, required this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: .94),
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: const Color(0x2E2A1812),
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        icon: Icon(icon, color: AppColors.ink),
      ),
    );
  }
}
