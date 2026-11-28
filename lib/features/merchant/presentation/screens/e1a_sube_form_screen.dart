import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../../core/api/api_exception.dart';
import '../../../../core/config/env.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../discover/data/discover_repository.dart' show kDefaultCenterLat, kDefaultCenterLng;
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_widgets.dart';

/// OSM Nominatim ters adres (anahtarsız). Hata/zaman aşımında `null`.
Future<({String address, String? district})?> _reverseGeocode(LatLng p, CancelToken token) async {
  try {
    final res =
        await Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 5),
            headers: const {'User-Agent': kUserAgentPackage, 'Accept-Language': 'tr'},
          ),
        ).get<Map<String, dynamic>>(
          '${AppEnv.nominatimBase}/reverse',
          queryParameters: {'format': 'jsonv2', 'lat': p.latitude, 'lon': p.longitude, 'zoom': 18},
          cancelToken: token,
        );
    final data = res.data;
    if (data == null) return null;
    final a = (data['address'] as Map?)?.cast<String, dynamic>() ?? const {};
    final parts = [
      a['suburb'] ?? a['neighbourhood'] ?? a['quarter'],
      [a['road'], if (a['house_number'] != null) 'No:${a['house_number']}'].whereType<String>().join(' '),
    ].whereType<String>().where((s) => s.trim().isNotEmpty).toList();
    final district = (a['town'] ?? a['county'] ?? a['city_district']) as String?;
    final city = (a['province'] ?? a['city'] ?? a['state']) as String?;
    final tail = [district, city].whereType<String>().join('/');
    final address = [...parts, if (tail.isNotEmpty) tail].join(', ');
    return address.isEmpty ? null : (address: address, district: district);
  } catch (_) {
    return null;
  }
}

/// E1.a · Şube ekle / düzenle: haritada ortadaki iğne, "Konumumu kullan", şube adı, açık adres, telefon (isteğe bağlı).
/// Kayıt taslağına (E1) yazar; [branchId] taslaktaki şubenin `localId`'si.
/// [live] (E9, onaylı işletme): taslak yerine doğrudan şube uçlarına yazar; [branchId] sunucu kimliği.
class E1aSubeFormScreen extends ConsumerStatefulWidget {
  const E1aSubeFormScreen({super.key, this.branchId, this.live = false});
  final String? branchId;
  final bool live;

  @override
  ConsumerState<E1aSubeFormScreen> createState() => _E1aSubeFormScreenState();
}

class _E1aSubeFormScreenState extends ConsumerState<E1aSubeFormScreen> {
  // Canlı modda ilk kez işletme yüklendikten sonra okunur (bkz. build).
  late final BranchInput? _existing =
      (widget.live
              ? (ref.read(ownBusinessProvider).value?.branches ?? const []).map(BranchInput.fromBranch)
              : ref.read(registrationDraftProvider).branches)
          .where((b) => b.localId == widget.branchId)
          .firstOrNull;
  late final _name = TextEditingController(
    text: _existing?.name ?? (!widget.live && ref.read(registrationDraftProvider).branches.isEmpty ? 'Merkez' : ''),
  );
  late final _address = TextEditingController(text: _existing?.address ?? '');
  late final _phone = TextEditingController(text: _existing?.phone ?? '');
  late final _hours = TextEditingController(text: _existing?.workingHours ?? '');
  final _map = MapController();
  late LatLng _center = _existing == null
      ? const LatLng(kDefaultCenterLat, kDefaultCenterLng)
      : LatLng(_existing.lat, _existing.lng);
  late bool _picked = _existing != null;
  late String? _district = _existing?.district;
  bool _addressEdited = false;
  bool _locating = false;
  bool _submitted = false;
  bool _saving = false;
  Map<String, String> _serverErrors = const {};
  Timer? _debounce;
  CancelToken? _geoToken;

  @override
  void dispose() {
    _debounce?.cancel();
    _geoToken?.cancel();
    _map.dispose();
    for (final c in [_name, _address, _phone, _hours]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onMoved(MapCamera camera, bool hasGesture) {
    if (!hasGesture) return;
    _center = camera.center;
    if (!_picked) setState(() => _picked = true);
    _scheduleGeocode();
  }

  void _scheduleGeocode({bool immediate = false}) {
    if (!ref.read(mapTilesEnabledProvider)) return; // testte ağ yok
    _debounce?.cancel();
    _debounce = Timer(immediate ? Duration.zero : const Duration(milliseconds: 800), () async {
      _geoToken?.cancel();
      final token = _geoToken = CancelToken();
      final r = await _reverseGeocode(_center, token);
      if (!mounted || r == null || _addressEdited) return;
      setState(() {
        _address.text = r.address;
        _district = r.district;
      });
    });
  }

  /// Yeni şubede harita hazır olunca gerçek konumu bir kez dene: alınırsa nokta seçilmiş sayılır ve adres dolar.
  /// Alınamazsa varsayılan merkezde kalır ("Haritada şubenin yerini seç." uyarısı geçerli).
  Future<void> _initialLocate() async {
    if (_existing != null || !ref.read(mapTilesEnabledProvider)) return; // testte konum/ağ yok
    try {
      final service = ref.read(locationServiceProvider);
      if (await service.request() != LocationAccess.granted || !mounted) return;
      final pos = await service.current();
      if (pos == null || !mounted || _picked) return;
      _center = LatLng(pos.latitude, pos.longitude);
      _map.move(_center, 17);
      setState(() => _picked = true);
      _scheduleGeocode(immediate: true);
    } catch (_) {
      // Konum alınamadı: varsayılan merkez.
    }
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    final service = ref.read(locationServiceProvider);
    final access = await service.request();
    if (!mounted) return;
    if (access != LocationAccess.granted) {
      setState(() => _locating = false);
      AppSnack.show('Konum izni verilmedi. Haritayı kaydırarak şubenin yerini seç.');
      return;
    }
    final pos = await service.current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos == null) return;
    _center = LatLng(pos.latitude, pos.longitude);
    _map.move(_center, 17);
    setState(() => _picked = true);
    _scheduleGeocode();
  }

  String? get _nameError {
    final n = _name.text.trim();
    return _submitted && (n.length < 2 || n.length > 60) ? 'Şube adını yaz.' : _serverErrors['name'];
  }

  String? get _addressError {
    final a = _address.text.trim();
    return _submitted && (a.length < 10 || a.length > 250) ? 'Açık adresi yaz.' : _serverErrors['address'];
  }

  String? get _phoneError {
    final p = _phone.text.trim();
    return _submitted && p.isNotEmpty && !RegExp(r'^[+0-9 ()\-]{10,20}$').hasMatch(p)
        ? 'Geçerli bir telefon numarası yaz.'
        : _serverErrors['phone'];
  }

  String? get _mapError => _submitted && !_picked ? 'Haritada şubenin yerini seç.' : null;

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _serverErrors = const {};
    });
    if (_nameError != null || _addressError != null || _phoneError != null || _mapError != null) return;
    final input = BranchInput(
      localId: _existing?.localId ?? 'local-${DateTime.now().microsecondsSinceEpoch}',
      serverId: _existing?.serverId,
      name: _name.text,
      address: _address.text,
      district: _district,
      phone: _phone.text.trim().isEmpty ? null : _phone.text,
      workingHours: _hours.text.trim().isEmpty ? null : _hours.text,
      lat: _center.latitude,
      lng: _center.longitude,
    );
    if (!widget.live) {
      ref.read(registrationDraftProvider.notifier).upsertBranch(input);
      context.pop();
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = ref.read(merchantRepositoryProvider);
      final id = _existing?.serverId;
      id == null ? await repo.createBranch(input) : await repo.updateBranch(id, input);
      if (!mounted) return;
      _afterLiveChange();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _serverErrors = e.fieldErrors;
      });
      AppSnack.show(e.message);
    }
  }

  /// Canlı modda kayıt/silme sonrası: işletme ve şube adını taşıyan listeler tazelenir, E9'a dönülür.
  void _afterLiveChange() {
    ref.invalidate(ownBusinessProvider);
    refreshMerchantData(ref);
    AppSnack.show('Kaydedildi');
    context.pop();
  }

  Future<void> _delete() async {
    if (widget.live) return _deleteLive();
    final branches = ref.read(registrationDraftProvider).branches;
    if (branches.length <= 1) {
      AppSnack.show('En az bir şube kalmalı.');
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: 'Bu şubeyi silmek istiyor musun?',
      confirmLabel: 'Sil',
      danger: true,
    );
    if (!ok || !mounted) return;
    ref.read(registrationDraftProvider.notifier).removeBranch(_existing!.localId);
    context.pop();
  }

  /// Son şube (409 `last_branch`) ve ilanı/siparişi olan şube (409 `branch_in_use`) kararı sunucuda; mesajı gösterilir.
  Future<void> _deleteLive() async {
    if (_saving) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Bu şubeyi silmek istiyor musun?',
      confirmLabel: 'Sil',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(merchantRepositoryProvider).deleteBranch(_existing!.serverId!);
      if (!mounted) return;
      ref.invalidate(ownBusinessProvider);
      refreshMerchantData(ref);
      AppSnack.show('Şube silindi');
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnack.show(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.live) {
      // Mevcut değerler işletmeden okunur; yüklenmeden form kurulmaz (izlemek provider'ı da canlı tutar).
      final business = ref.watch(ownBusinessProvider);
      if (!business.hasValue) {
        return Scaffold(
          appBar: AppBar(title: Text(widget.branchId == null ? 'Şube ekle' : 'Şubeyi düzenle')),
          body: AsyncView(
            value: business,
            onRetry: () => ref.invalidate(ownBusinessProvider),
            data: (_) => const SizedBox.shrink(),
          ),
        );
      }
    }
    final tiles = ref.watch(mapTilesEnabledProvider);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Kapat', onPressed: () => context.pop()),
        title: Text(_existing == null ? 'Şube ekle' : 'Şubeyi düzenle'),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        // Alt çubuk klavyenin arkasında kalmasın: klavye yüksekliği kadar yukarı taşınır.
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          12 + MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: AppButton(label: 'Kaydet', loading: _saving, onPressed: _save),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(
            height: 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: 16,
                    onPositionChanged: _onMoved,
                    onMapReady: _initialLocate,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.drag | InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
                    ),
                  ),
                  children: [
                    if (tiles)
                      TileLayer(urlTemplate: AppEnv.osmTileUrl, userAgentPackageName: kUserAgentPackage)
                    else
                      const ColoredBox(color: AppColors.muteSoft, child: SizedBox.expand()),
                  ],
                ),
                const MapCenterPin(),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Material(
                    color: AppColors.surface,
                    elevation: 2,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      onTap: _locating ? null : _useMyLocation,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _locating
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.my_location_rounded, size: 18, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text('Konumumu kullan', style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (tiles)
                  const Positioned(
                    left: 4,
                    bottom: 2,
                    child: Text('© OpenStreetMap', style: TextStyle(fontSize: 9, color: AppColors.mute)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HintLine(
                  _mapError ?? 'Haritayı kaydırıp iğneyi şubenin kapısına getir.',
                  icon: _mapError != null ? Icons.error_rounded : Icons.touch_app_outlined,
                  error: _mapError != null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Şube adı',
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  errorText: _nameError,
                  inputFormatters: [LengthLimitingTextInputFormatter(60)],
                  onChanged: (_) => _submitted ? setState(() {}) : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Açık adres',
                  controller: _address,
                  maxLines: 3,
                  errorText: _addressError,
                  inputFormatters: [LengthLimitingTextInputFormatter(250)],
                  onChanged: (_) {
                    _addressEdited = true;
                    if (_submitted) setState(() {});
                  },
                ),
                const SizedBox(height: 6),
                const HintLine('Haritadaki noktadan doldu, düzenleyebilirsin.'),
                const SizedBox(height: 16),
                FieldBlock(
                  label: 'Şube telefonu',
                  optional: true,
                  hint: 'Müşteri sipariş sonrası "Ara" ile ulaşabilir.',
                  hintIcon: Icons.visibility_outlined,
                  child: AppTextField(
                    controller: _phone,
                    prefixIcon: Icons.call_outlined,
                    keyboardType: TextInputType.phone,
                    errorText: _phoneError,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[+0-9 ()\-]')),
                      LengthLimitingTextInputFormatter(20),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FieldBlock(
                  label: 'Çalışma saatleri',
                  optional: true,
                  hint: 'Müşteri şubenin adresinin altında görür.',
                  hintIcon: Icons.visibility_outlined,
                  child: AppTextField(
                    key: const ValueKey('working-hours'),
                    controller: _hours,
                    hint: 'Hafta içi 08:00–20:00, Cmt 09:00–18:00',
                    prefixIcon: Icons.schedule_outlined,
                    errorText: _serverErrors['working_hours'],
                    inputFormatters: [LengthLimitingTextInputFormatter(160)],
                  ),
                ),
                if (_existing != null) ...[
                  const SizedBox(height: 24),
                  AppButton(label: 'Şubeyi sil', variant: AppButtonVariant.danger, onPressed: _delete),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
