import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/models/domain.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../discover/providers/discover_providers.dart' show businessRulesProvider, categoriesProvider;
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_listing_actions.dart';
import '../widgets/merchant_widgets.dart';

/// E4 · İlan oluştur / düzenle. Zorunlu: fotoğraf, ad, fiyat, teslim aralığı (en uzun süre sunucu ayarı).
/// İsteğe bağlı alanlar "Daha fazla bilgi ekle" akordeonunda. E4.a önizleme, E4.b yayından kaldır.
class E4IlanFormScreen extends ConsumerStatefulWidget {
  const E4IlanFormScreen({super.key, this.listingId, this.initialStart, this.initialEnd});
  final String? listingId;

  /// Varsayılan teslim aralığını ezmek için (test).
  final DateTime? initialStart;
  final DateTime? initialEnd;

  @override
  ConsumerState<E4IlanFormScreen> createState() => _E4IlanFormScreenState();
}

class _E4IlanFormScreenState extends ConsumerState<E4IlanFormScreen> {
  static const _accordionFields = {
    'old_price',
    'stock',
    'category',
    'allergens',
    'expires_on',
    'container_discount',
    'contains_packaged',
    'stt_confirmed',
    'description',
  };

  final _title = TextEditingController();
  final _price = TextEditingController();
  final _oldPrice = TextEditingController();
  final _container = TextEditingController(text: '5');
  final _otherAllergen = TextEditingController();
  final _desc = TextEditingController();

  final _photoKey = GlobalKey();
  final _titleKey = GlobalKey();
  final _priceKey = GlobalKey();
  final _pickupKey = GlobalKey();
  final _moreKey = GlobalKey();
  final _branchKey = GlobalKey();

  bool _prefilled = false;
  MerchantListing? _source;

  /// "Kopyala ve yeni ilan aç": yeni fotoğraf seçilmezse sunucu bu ilanın fotoğraflarını kopyalar.
  String? _copySourceId;
  String _type = 'product';
  String? _branchId;
  List<String> _remotePhotos = [];
  List<String> _localPhotos = [];
  int _stock = 1;
  late DateTime _start;
  late DateTime _end;
  String? _category;
  final Set<String> _allergens = {};
  bool _otherOn = false;
  DateTime? _expires;
  bool _containerOn = false;
  bool _stt = false;
  bool _expanded = false;
  bool _dirty = false;
  bool _loading = false;
  Map<String, String> _errors = const {};

  bool get _isEdit => widget.listingId != null;
  bool get _locked => _source?.isLocked ?? false;
  bool get _pickupLocked => (_source?.openOrderCount ?? 0) > 0;
  int get _committed => _source?.committedQuantity ?? 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    var start = DateTime(now.year, now.month, now.day, now.hour + 2);
    if (start.hour >= 23 || start.day != now.day) start = DateTime(now.year, now.month, now.day + 1, 20);
    _start = widget.initialStart ?? start;
    _end = widget.initialEnd ?? _start.add(const Duration(hours: 1));
    // Kategoriler önceki açılışta yüklenemediyse (ağ) yeniden dene.
    if (ref.read(categoriesProvider).hasError) Future.microtask(() => ref.invalidate(categoriesProvider));
    if (!_isEdit) {
      final copy = ref.read(listingCopySourceProvider);
      if (copy != null) {
        _prefill(copy, copy: true);
        Future.microtask(() => ref.read(listingCopySourceProvider.notifier).set(null));
      }
      _prefilled = true;
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _price, _oldPrice, _container, _otherAllergen, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  void _prefill(MerchantListing m, {bool copy = false}) {
    final l = m.listing;
    if (copy) {
      _copySourceId = m.id;
    } else {
      _source = m;
    }
    _type = l.type.value == 'surprise' ? 'surprise' : 'product';
    _branchId = l.branch?.id;
    _remotePhotos = [...l.photos];
    _title.text = l.title;
    _price.text = moneyInput(l.price);
    _oldPrice.text = moneyInput(l.oldPrice);
    _stock = copy ? (m.totalStock > 0 ? m.totalStock : 1) : (m.totalStock > 0 ? m.totalStock : l.stock);
    if (!copy) {
      _start = l.pickupStart.toLocal();
      _end = l.pickupEnd.toLocal();
    } else {
      // Kopyada aynı saatler, bugün (geçtiyse yarın).
      final now = DateTime.now();
      final s = l.pickupStart.toLocal(), e = l.pickupEnd.toLocal();
      var start = DateTime(now.year, now.month, now.day, s.hour, s.minute);
      if (start.isBefore(now)) start = start.add(const Duration(days: 1));
      _start = start;
      _end = start.add(e.difference(s));
    }
    _category = l.category?.id;
    for (final a in l.allergens) {
      if (kAllergens.any((x) => x.value == a.value)) {
        _allergens.add(a.value);
      } else {
        _otherOn = true;
        _otherAllergen.text = a.label;
      }
    }
    _expires = copy ? null : l.expiresOn;
    _containerOn = l.hasContainerDiscount;
    if (l.hasContainerDiscount) _container.text = moneyInput(l.containerDiscount);
    _stt = l.sttConfirmed;
    _desc.text = l.description ?? '';
    if (l.oldPrice != null || l.category != null || l.allergens.isNotEmpty || l.hasContainerDiscount) {
      _expanded = true;
    }
  }

  void _touch() {
    if (!_dirty) setState(() => _dirty = true);
  }

  DateTime _todayStart() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  int get _dayOffset => DateTime(_start.year, _start.month, _start.day).difference(_todayStart()).inDays.clamp(0, 1);

  void _setDay(int offset) {
    final base = _todayStart().add(Duration(days: offset));
    setState(() {
      _start = DateTime(base.year, base.month, base.day, _start.hour, _start.minute);
      final endSameDay = DateTime(base.year, base.month, base.day, _end.hour, _end.minute);
      _end = endSameDay;
      _dirty = true;
      _errors = Map.of(_errors)
        ..remove('pickup_end')
        ..remove('pickup_start');
    });
  }

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _start : _end;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t == null) return;
    setState(() {
      final d = DateTime(_start.year, _start.month, _start.day, t.hour, t.minute);
      if (start) {
        final dur = _end.difference(_start);
        _start = d;
        // Bitiş başlangıçtan önceyse aynı süreyi koru.
        if (!_end.isAfter(_start)) {
          _end = _start.add(dur.isNegative || dur == Duration.zero ? const Duration(hours: 1) : dur);
        }
      } else {
        _end = d;
      }
      _dirty = true;
      _errors = Map.of(_errors)
        ..remove('pickup_end')
        ..remove('pickup_start');
    });
  }

  Future<void> _pickExpiry() async {
    final today = _todayStart();
    final d = await showDatePicker(
      context: context,
      initialDate: _expires ?? today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (d != null) {
      setState(() {
        _expires = d;
        _dirty = true;
      });
    }
  }

  Future<void> _addPhoto() async {
    final path = await pickPhoto(context, ref);
    if (path == null || !mounted) return;
    setState(() {
      // Düzenlemede yeni fotoğraf gönderilirse sunucu tümünü değiştirir.
      if (_localPhotos.isEmpty) _remotePhotos = [];
      _localPhotos = [..._localPhotos, path];
      _dirty = true;
      _errors = Map.of(_errors)..remove('photos');
    });
  }

  ListingDraft _draft() => ListingDraft(
    listingId: widget.listingId,
    type: _type,
    branchId: _branchId,
    localPhotos: _localPhotos,
    remotePhotos: _remotePhotos,
    title: _title.text,
    price: parseMoney(_price.text),
    oldPrice: parseMoney(_oldPrice.text),
    stock: _stock,
    pickupStart: _start,
    pickupEnd: _end,
    category: _category,
    allergens: [..._allergens, if (_otherOn && _otherAllergen.text.trim().isNotEmpty) _otherAllergen.text.trim()],
    expiresOn: _expires,
    containerDiscount: _containerOn ? parseMoney(_container.text) : null,
    containsPackaged: _stt,
    sttConfirmed: _stt,
    description: _desc.text,
    sourceListingId: _localPhotos.isEmpty ? _copySourceId : null,
    lockPricing: _locked,
    lockPickup: _pickupLocked,
  );

  Map<String, String> _validate({bool forPreview = false}) {
    final e = <String, String>{};
    final d = _draft();
    final branches = ref.read(ownBusinessProvider).value?.branches ?? const [];
    if (!forPreview && d.photoCount == 0) e['photos'] = 'En az bir fotoğraf ekle.';
    if (branches.length > 1 && _branchId == null) {
      e['branch_id'] = 'Ürünün hangi şubeden teslim edileceğini seç.';
    }
    final title = d.title.trim();
    if (title.length < 3) {
      e['title'] = 'Ürün adını yaz.';
    } else if (title.length > 80) {
      e['title'] = 'Ad en fazla 80 karakter olabilir.';
    }
    if (d.price == null) {
      e['price'] = 'Fiyatı yaz.';
    } else if (d.price! <= 0) {
      e['price'] = "Fiyat 0'dan büyük olmalı.";
    }
    if (d.oldPrice != null && d.price != null && d.oldPrice! <= d.price!) {
      e['old_price'] = 'Eski fiyat, satış fiyatından yüksek olmalı.';
    }
    if (_stock < 1) {
      e['stock'] = 'Stok en az 1 olmalı.';
    } else if (_stock < _committed) {
      e['stock'] = 'Stok, satılan adetten ($_committed) az olamaz.';
    }
    if (!_pickupLocked) {
      if (!_end.isAfter(_start)) {
        e['pickup_end'] = 'Bitiş saati başlangıçtan sonra olmalı.';
      } else if (_end.isBefore(DateTime.now())) {
        e['pickup_end'] = 'Teslim aralığı geçmiş bir saat olamaz.';
      } else {
        // Sınır sunucu ayarı; henüz yüklenmediyse kontrolü sunucu yapar (422 → pickup_end).
        final maxHours = ref.read(businessRulesProvider).value?.maxPickupHours;
        if (maxHours != null && _end.difference(_start) > Duration(hours: maxHours)) {
          e['pickup_end'] = 'Teslim aralığı en fazla $maxHours saat olabilir.';
        }
      }
    }
    if (_containerOn) {
      final c = parseMoney(_container.text);
      if (c == null || c <= 0 || (d.price != null && c >= d.price!)) {
        e['container_discount'] = 'İndirim, fiyattan küçük olmalı.';
      }
    }
    if (_expires != null && _expires!.isBefore(_todayStart())) {
      e['expires_on'] = 'Son tüketim tarihi geçmiş ürün satılamaz.';
    }
    return e;
  }

  void _showErrors(Map<String, String> errors) {
    setState(() {
      _errors = errors;
      if (errors.keys.any(_accordionFields.contains)) _expanded = true;
    });
    final order = [
      ('photos', _photoKey),
      ('branch_id', _branchKey),
      ('title', _titleKey),
      ('price', _priceKey),
      ('pickup_start', _pickupKey),
      ('pickup_end', _pickupKey),
    ];
    GlobalKey? target;
    for (final (k, key) in order) {
      if (errors.containsKey(k)) {
        target = key;
        break;
      }
    }
    target ??= errors.keys.any(_accordionFields.contains) ? _moreKey : null;
    final ctx = target?.currentContext;
    if (ctx != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (ctx.mounted) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 250), alignment: .1);
      });
    }
  }

  Future<void> _publish() async {
    FocusScope.of(context).unfocus();
    final errors = _validate();
    if (errors.isNotEmpty) return _showErrors(errors);
    setState(() => _loading = true);
    try {
      await saveListing(ref, _draft());
      if (!mounted) return;
      context.go(AppRoutes.merchantHome);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (e.fieldErrors.isNotEmpty) {
        _showErrors(e.fieldErrors);
      } else {
        AppSnack.show(e.message);
      }
    }
  }

  void _preview() {
    FocusScope.of(context).unfocus();
    final errors = _validate(forPreview: true);
    if (errors.isNotEmpty) return _showErrors(errors);
    setState(() => _errors = const {});
    ref.read(listingPreviewDraftProvider.notifier).set(_draft());
    context.push(AppRoutes.merchantListingPreview);
  }

  Future<void> _close() async {
    if (_dirty) {
      final ok = await showConfirmDialog(
        context,
        title: 'Değişiklikler kaydedilmeyecek. Çıkmak istiyor musun?',
        confirmLabel: 'Çık',
      );
      if (!ok || !mounted) return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.merchantHome);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isEdit && !_prefilled) {
      final value = ref.watch(merchantListingProvider(widget.listingId!));
      final data = value.value;
      if (data != null) {
        _prefill(data.listing);
        _prefilled = true;
      } else {
        return Scaffold(
          appBar: AppBar(title: const Text('İlanı düzenle')),
          body: AsyncView(
            value: value,
            onRetry: () => ref.invalidate(merchantListingProvider(widget.listingId!)),
            loading: const Padding(
              padding: EdgeInsets.all(AppSpacing.page),
              child: SkeletonList(count: 4, itemHeight: 90),
            ),
            data: (_) => const SizedBox.shrink(),
          ),
        );
      }
    }

    final branches = ref.watch(ownBusinessProvider).value?.branches ?? const <Branch>[];
    final categories = ref.watch(categoriesProvider).value ?? const <FoodCategory>[];
    final surprise = _type == 'surprise';
    final price = parseMoney(_price.text);
    final oldPrice = parseMoney(_oldPrice.text);
    final rules = ref.watch(businessRulesProvider).value;
    final rate = _source?.pricing?.commissionRate ?? rules?.commissionRate;
    final cancelDeadline =
        _source?.pricing?.cancelDeadline?.toLocal() ?? (rules == null ? null : _start.subtract(rules.cancelWindow));
    final untilStart = _start.difference(DateTime.now());

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Kapat', onPressed: _close),
          title: Text(_isEdit ? 'İlanı düzenle' : 'Yeni ilan'),
        ),
        bottomNavigationBar: _BottomBar(
          primaryLabel: _isEdit ? 'Kaydet' : 'Yayınla',
          loading: _loading,
          onPreview: _loading ? null : _preview,
          onPrimary: _publish,
        ),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 2, AppSpacing.page, 24),
          children: [
            if (_locked) ...[
              const NoteBox(
                variant: NoteVariant.warn,
                icon: Icons.lock_rounded,
                text: 'Satış başladığı için fiyat, tip ve şube değiştirilemez.',
              ),
              const SizedBox(height: 16),
            ],
            AppSegment<String>(
              options: const [
                ('product', 'Belli ürün', Icons.cake_rounded),
                ('surprise', 'Sürpriz paket', Icons.redeem_rounded),
              ],
              value: _type,
              onChanged: _locked
                  ? null
                  : (v) => setState(() {
                      _type = v;
                      _dirty = true;
                    }),
            ),
            if (branches.length > 1) ...[
              const SizedBox(height: 16),
              FieldBlock(
                key: _branchKey,
                label: 'Şube',
                error: _errors['branch_id'],
                child: DropdownButtonFormField<String>(
                  initialValue: _branchId,
                  hint: const Text('Şube seç'),
                  items: [for (final b in branches) DropdownMenuItem(value: b.id, child: Text(b.name))],
                  onChanged: _locked
                      ? null
                      : (v) => setState(() {
                          _branchId = v;
                          _dirty = true;
                        }),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text('Temel bilgiler', style: AppTextStyles.overline),
            const SizedBox(height: 10),
            _PhotoStrip(
              key: _photoKey,
              remote: _remotePhotos,
              local: _localPhotos,
              error: _errors['photos'],
              onAdd: _addPhoto,
              onRemoveLocal: (i) => setState(() {
                _localPhotos = [..._localPhotos]..removeAt(i);
                _dirty = true;
              }),
            ),
            const SizedBox(height: 16),
            Container(
              key: _titleKey,
              child: AppTextField(
                label: surprise ? 'Paket adı' : 'Ürün adı',
                hint: surprise ? 'Ör. Akşam fırın paketi' : 'Ör. Çikolatalı yaş pasta',
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                errorText: _errors['title'],
                inputFormatters: [LengthLimitingTextInputFormatter(80)],
                onChanged: (_) => _touch(),
              ),
            ),
            const SizedBox(height: 16),
            Column(
              key: _priceKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Fiyat',
                  controller: _price,
                  enabled: !_locked,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                  suffix: const _Suffix('TL'),
                  errorText: _errors['price'],
                  onChanged: (_) => setState(() => _dirty = true),
                ),
                if (rate != null && price != null && price > 0 && _errors['price'] == null) ...[
                  const SizedBox(height: 6),
                  _CommissionHint(price: price, rate: rate),
                ],
              ],
            ),
            const SizedBox(height: 16),
            _PickupField(
              key: _pickupKey,
              start: _start,
              end: _end,
              dayOffset: _dayOffset,
              locked: _pickupLocked,
              error: _errors['pickup_end'] ?? _errors['pickup_start'],
              hint: _pickupLocked
                  ? 'Bekleyen siparişi olan ilanın teslim aralığı değiştirilemez.'
                  : [
                      if (rules != null) 'En fazla ${rules.maxPickupHours} saat.',
                      if (cancelDeadline != null) 'Müşteri ${locativeTimeShort(cancelDeadline)} kadar iptal edebilir.',
                    ].join(' '),
              showShortWarning:
                  !_pickupLocked &&
                  rules != null &&
                  untilStart.inMinutes < rules.cancelWindowMinutes &&
                  _end.isAfter(DateTime.now()),
              onDay: _setDay,
              onPickTime: (start) => _pickTime(start: start),
            ),
            const SizedBox(height: 16),
            _MoreInfo(
              key: _moreKey,
              expanded: _expanded,
              onToggle: () => setState(() => _expanded = !_expanded),
              errors: _errors,
              oldPrice: _oldPrice,
              onOldPriceChanged: () => setState(() => _dirty = true),
              discount: (oldPrice != null && price != null && oldPrice > price && _errors['old_price'] == null)
                  ? (100 - price / oldPrice * 100).round()
                  : null,
              stock: _stock,
              minStock: _committed > 1 ? _committed : 1,
              onStock: (v) => setState(() {
                _stock = v;
                _dirty = true;
                _errors = Map.of(_errors)..remove('stock');
              }),
              categories: categories,
              category: _category,
              onCategory: (id) => setState(() {
                _category = _category == id ? null : id;
                _dirty = true;
              }),
              allergens: _allergens,
              onAllergen: (v) => setState(() {
                _allergens.contains(v) ? _allergens.remove(v) : _allergens.add(v);
                _dirty = true;
              }),
              otherOn: _otherOn,
              onOtherToggle: () => setState(() => _otherOn = !_otherOn),
              otherAllergen: _otherAllergen,
              expires: _expires,
              onPickExpiry: _pickExpiry,
              containerOn: _containerOn,
              onContainerToggle: (v) => setState(() {
                _containerOn = v;
                _dirty = true;
              }),
              container: _container,
              stt: _stt,
              onStt: (v) => setState(() {
                _stt = v;
                _dirty = true;
              }),
              description: _desc,
              onChanged: _touch,
            ),
            if (_isEdit &&
                _source != null &&
                !const {'removed', 'expired'}.contains(_source!.listing.status.value)) ...[
              const SizedBox(height: 24),
              AppButton(
                label: 'İlanı yayından kaldır',
                variant: AppButtonVariant.danger,
                onPressed: () async {
                  final removed = await confirmAndRemoveListing(context, ref, _source!);
                  if (removed && context.mounted) context.go(AppRoutes.merchantHome);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({
    super.key,
    required this.remote,
    required this.local,
    required this.error,
    required this.onAdd,
    required this.onRemoveLocal,
  });
  final List<String> remote;
  final List<String> local;
  final String? error;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemoveLocal;

  @override
  Widget build(BuildContext context) {
    final all = [...remote, ...local];
    return FieldBlock(
      label: 'Fotoğraf',
      error: error,
      child: SizedBox(
        height: 84,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 0; i < all.length; i++) ...[
              ListingThumb(
                photo: all[i],
                width: 84,
                height: 84,
                radius: 14,
                iconSize: 36,
                overlay: Stack(
                  children: [
                    if (i == 0) const Positioned(left: 6, bottom: 6, child: _CoverTag()),
                    if (i >= remote.length)
                      Positioned(
                        right: 2,
                        top: 2,
                        child: GestureDetector(
                          onTap: () => onRemoveLocal(i - remote.length),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(color: AppColors.scrim, shape: BoxShape.circle),
                            child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
            ],
            if (all.length < 5)
              UploadBox(
                key: const ValueKey('add-photo'),
                width: 84,
                label: '${all.length}/5',
                error: error != null,
                onTap: onAdd,
              ),
          ],
        ),
      ),
    );
  }
}

class _CoverTag extends StatelessWidget {
  const _CoverTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppRadius.badge)),
      alignment: Alignment.center,
      child: const Text(
        'Kapak',
        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _PickupField extends StatelessWidget {
  const _PickupField({
    super.key,
    required this.start,
    required this.end,
    required this.dayOffset,
    required this.locked,
    required this.error,
    required this.hint,
    required this.showShortWarning,
    required this.onDay,
    required this.onPickTime,
  });
  final DateTime start;
  final DateTime end;
  final int dayOffset;
  final bool locked;
  final String? error;
  final String hint;
  final bool showShortWarning;
  final ValueChanged<int> onDay;
  final ValueChanged<bool> onPickTime; // true → başlangıç

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldBlock(
          label: 'Teslim aralığı',
          error: error,
          hint: error == null ? hint : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  AppChip(label: 'Bugün', selected: dayOffset == 0, onTap: locked ? null : () => onDay(0)),
                  const SizedBox(width: 8),
                  AppChip(label: 'Yarın', selected: dayOffset == 1, onTap: locked ? null : () => onDay(1)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _TimeBox(
                      key: const ValueKey('pickup-start'),
                      time: start,
                      error: error != null,
                      onTap: locked ? null : () => onPickTime(true),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('–', style: TextStyle(color: AppColors.mute)),
                  ),
                  Expanded(
                    child: _TimeBox(
                      key: const ValueKey('pickup-end'),
                      time: end,
                      error: error != null,
                      onTap: locked ? null : () => onPickTime(false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showShortWarning) ...[
          const SizedBox(height: 10),
          const NoteBox(
            variant: NoteVariant.warn,
            text: 'Teslim 1 saatten kısa sürede başlıyor; müşteriler bu siparişi iptal edemeyecek.',
          ),
        ],
      ],
    );
  }
}

class _MoreHeader extends StatelessWidget {
  const _MoreHeader({required this.expanded, required this.onToggle});
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final title = AppTextStyles.body.copyWith(fontWeight: FontWeight.w700);
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              expanded ? Icons.remove_circle_outline_rounded : Icons.add_circle_outline_rounded,
              color: AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: expanded
                  ? Text('Daha fazla bilgi', style: title)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Daha fazla bilgi ekle', style: title),
                        Text(
                          'Eski fiyat, stok, kategori, alerjen, son tüketim, kap',
                          style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
            ),
            Icon(expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppColors.mute),
          ],
        ),
      ),
    );
  }
}

/// "Daha fazla bilgi" akordeonu: eski fiyat, stok, kategori, alerjen, STT, kap indirimi, açıklama.
class _MoreInfo extends StatelessWidget {
  const _MoreInfo({
    super.key,
    required this.expanded,
    required this.onToggle,
    required this.errors,
    required this.oldPrice,
    required this.discount,
    required this.stock,
    required this.minStock,
    required this.onStock,
    required this.categories,
    required this.category,
    required this.onCategory,
    required this.allergens,
    required this.onAllergen,
    required this.otherOn,
    required this.onOtherToggle,
    required this.otherAllergen,
    required this.expires,
    required this.onPickExpiry,
    required this.containerOn,
    required this.onContainerToggle,
    required this.container,
    required this.stt,
    required this.onStt,
    required this.description,
    required this.onChanged,
    required this.onOldPriceChanged,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final Map<String, String> errors;
  final TextEditingController oldPrice;
  final int? discount;
  final int stock;
  final int minStock;
  final ValueChanged<int> onStock;
  final List<FoodCategory> categories;
  final String? category;
  final ValueChanged<String> onCategory;
  final Set<String> allergens;
  final ValueChanged<String> onAllergen;
  final bool otherOn;
  final VoidCallback onOtherToggle;
  final TextEditingController otherAllergen;
  final DateTime? expires;
  final VoidCallback onPickExpiry;
  final bool containerOn;
  final ValueChanged<bool> onContainerToggle;
  final TextEditingController container;
  final bool stt;
  final ValueChanged<bool> onStt;
  final TextEditingController description;
  final VoidCallback onChanged;
  final VoidCallback onOldPriceChanged;

  @override
  Widget build(BuildContext context) {
    final moneyFormatter = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MoreHeader(expanded: expanded, onToggle: onToggle),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Eski fiyat',
                          controller: oldPrice,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: moneyFormatter,
                          suffix: const _Suffix('TL'),
                          errorText: errors['old_price'],
                          onChanged: (_) => onOldPriceChanged(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Stok', style: AppTextStyles.label),
                          const SizedBox(height: 6),
                          _Stepper(value: stock, min: minStock, onChanged: onStock),
                        ],
                      ),
                    ],
                  ),
                  if (errors['stock'] != null) ...[
                    const SizedBox(height: 6),
                    HintLine(errors['stock']!, icon: Icons.error_rounded, error: true),
                  ],
                  if (discount != null) ...[
                    const SizedBox(height: 6),
                    HintLine(
                      'Müşteri %$discount indirim görecek.',
                      icon: Icons.sell_outlined,
                      color: AppColors.ok,
                      bold: true,
                    ),
                  ],
                  const SizedBox(height: 16),
                  FieldBlock(
                    label: 'Kategori',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in categories)
                          AppChip(
                            label: c.name.replaceAll(' / ', '/'),
                            selected: category == c.id,
                            icon: category == c.id ? Icons.check_rounded : null,
                            onTap: () => onCategory(c.id),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FieldBlock(
                    label: 'Alerjenler',
                    hint:
                        'Alerjen bilgisini doğru girmek senin sorumluluğunda. Müşteri isterse içerik bilgisini vermelisin.',
                    hintIcon: Icons.info_outline_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final a in kAllergens)
                              AppChip(
                                label: a.label,
                                selected: allergens.contains(a.value),
                                onTap: () => onAllergen(a.value),
                              ),
                            AppChip(label: '+ Diğer', selected: otherOn, onTap: onOtherToggle),
                          ],
                        ),
                        if (otherOn) ...[
                          const SizedBox(height: 8),
                          AppTextField(
                            controller: otherAllergen,
                            hint: 'Diğer alerjen',
                            inputFormatters: [LengthLimitingTextInputFormatter(200)],
                            onChanged: (_) => onChanged(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FieldBlock(
                    label: 'Son tüketim tarihi',
                    error: errors['expires_on'],
                    child: _InputBox(
                      icon: Icons.event_outlined,
                      text: expires == null ? 'Tarih seç' : DateFormat('dd.MM.yyyy').format(expires!),
                      placeholder: expires == null,
                      onTap: onPickExpiry,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kabını getirene indirim',
                              style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const Text('Plastik kap kurtarılır', style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                      if (containerOn)
                        SizedBox(
                          width: 92,
                          child: AppTextField(
                            controller: container,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: moneyFormatter,
                            suffix: const _Suffix('TL'),
                            onChanged: (_) => onChanged(),
                          ),
                        ),
                      const SizedBox(width: 8),
                      Switch(value: containerOn, onChanged: onContainerToggle),
                    ],
                  ),
                  if (errors['container_discount'] != null) ...[
                    const SizedBox(height: 6),
                    HintLine(errors['container_discount']!, icon: Icons.error_rounded, error: true),
                  ],
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: stt,
                    onChanged: (v) => onStt(v ?? false),
                    title: const Text('Son tüketim tarihi geçmiş ürün koymadım.', style: AppTextStyles.small),
                  ),
                  if (errors['stt_confirmed'] != null)
                    HintLine(errors['stt_confirmed']!, icon: Icons.error_rounded, error: true),
                  const SizedBox(height: 8),
                  AppTextField(
                    label: 'Açıklama',
                    controller: description,
                    maxLines: 4,
                    hint: 'Ör. Bugün üretildi, 8 dilim.',
                    errorText: errors['description'],
                    inputFormatters: [LengthLimitingTextInputFormatter(500)],
                    onChanged: (_) => onChanged(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "19:00'a" gibi yönelme eki (iptal son saati).
String locativeTimeShort(DateTime t) {
  final l = t.toLocal();
  final text = Fmt.time(l);
  final n = l.minute != 0 ? l.minute : l.hour;
  final String suffix;
  if (n == 0) {
    suffix = 'a';
  } else if (n % 10 != 0) {
    suffix = switch (n % 10) {
      1 || 5 || 8 => 'e',
      2 || 7 => 'ye',
      3 || 4 => 'e',
      6 => 'ya',
      _ => 'a', // 9 dokuz
    };
  } else {
    suffix = switch (n ~/ 10 % 10) {
      1 || 3 => 'a', // on, otuz
      4 => 'a', // kırk
      2 => 'ye', // yirmi
      _ => 'ye', // elli
    };
  }
  return "$text'$suffix";
}

class _CommissionHint extends StatelessWidget {
  const _CommissionHint({required this.price, required this.rate});
  final double price;
  final double rate;

  @override
  Widget build(BuildContext context) {
    final commission = (price * rate).round() / 100;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(Icons.percent_rounded, size: 15, color: AppColors.mute),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'Her satıştan ${Fmt.percent(rate)} komisyon kesilir. Bu satıştan eline ',
              children: [
                TextSpan(
                  text: Fmt.money(price - commission),
                  style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700),
                ),
                const TextSpan(text: ' geçer.'),
              ],
            ),
            style: AppTextStyles.caption,
          ),
        ),
      ],
    );
  }
}

class _Suffix extends StatelessWidget {
  const _Suffix(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 14),
    child: Align(
      widthFactor: 1,
      child: Text(
        text,
        style: const TextStyle(color: AppColors.mute, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class _InputBox extends StatelessWidget {
  const _InputBox({required this.icon, required this.text, this.onTap, this.error = false, this.placeholder = false});
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  final bool error;
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        height: AppSpacing.inputHeight,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: onTap == null ? AppColors.disabledBg : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: error ? AppColors.err : AppColors.line2, width: error ? 2 : 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, size: 21, color: AppColors.mute),
            const SizedBox(width: 10),
            Text(
              text,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: placeholder ? AppColors.placeholder : AppColors.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  const _TimeBox({super.key, required this.time, this.onTap, this.error = false});
  final DateTime time;
  final VoidCallback? onTap;
  final bool error;

  @override
  Widget build(BuildContext context) =>
      _InputBox(icon: Icons.schedule_rounded, text: Fmt.time(time), onTap: onTap, error: error);
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.onChanged, this.min = 1}) : max = 999;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.inputHeight,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.line2, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Azalt',
            color: AppColors.primary,
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: AppTextStyles.h3.copyWith(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
          ),
          IconButton(
            tooltip: 'Artır',
            color: AppColors.primary,
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.primaryLabel,
    required this.loading,
    required this.onPreview,
    required this.onPrimary,
  });
  final String primaryLabel;
  final bool loading;
  final VoidCallback? onPreview;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
      child: Row(
        children: [
          AppButton.outline(label: 'Önizle', size: AppButtonSize.medium, expand: false, onPressed: onPreview),
          const SizedBox(width: 12),
          Expanded(
            child: AppButton(label: primaryLabel, loading: loading, onPressed: onPrimary),
          ),
        ],
      ),
    );
  }
}
