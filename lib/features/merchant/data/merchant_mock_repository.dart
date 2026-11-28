import '../../../core/api/api_exception.dart';
import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import '../../../core/utils/formatters.dart';
import 'merchant_repository.dart';

/// Lale Pastanesi (esnaf@gunsonu.test) gözünden bellekte sahte esnaf verisi.
///
/// Teslim kodu: mock müşteri siparişinin kodu **4829** (GS-7K2M, QR `gs-mock-qr-7K2M`).
/// Diğer bekleyen mock siparişlerin kodları: 2580 (GS-4MKC), 3690 (GS-8ZAP). Yanlış kod 5 kez → `pin_locked`.
/// Durum statik tutulur: uygulama açık kaldıkça teslim/ilan değişiklikleri korunur.
class MockMerchantRepository implements MerchantRepository {
  MockMerchantRepository({this.latency = const Duration(milliseconds: 450)});
  final Duration latency;

  // ---------------- durum ----------------

  static List<MerchantOrder>? _ordersState;
  static List<MerchantListing>? _listingsState;
  static OwnBusiness? _businessState;
  static final Map<String, String> _pins = {};
  static final Map<String, String> _qrs = {};
  static final Map<String, int> _attempts = {};
  static int _looseAttempts = 0;
  static int _seq = 100;

  /// Testler için: durumu baştan kur.
  static void reset() {
    _ordersState = null;
    _listingsState = null;
    _businessState = null;
    _pins.clear();
    _qrs.clear();
    _attempts.clear();
    _looseAttempts = 0;
  }

  static DateTime _today(int h, [int m = 0]) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day, h, m);
  }

  static const _paid = LabeledValue('paid', 'Teslim bekliyor', merchantLabel: 'Bekleyen');
  static const _delivered = LabeledValue('delivered', 'Teslim alındı', merchantLabel: 'Teslim edildi');
  static const _noShow = LabeledValue('no_show', 'Gelmedin', merchantLabel: 'Gelmedi');
  static const _held = LabeledValue('held', 'Emanette');
  static const _released = LabeledValue('released', 'Serbest');

  static List<MerchantOrder> get _orders => _ordersState ??= _seedOrders();
  static List<MerchantListing> get _listings {
    _orders; // ilan sayıları sipariş durumuna bağlı
    return _listingsState ??= _seedListings();
  }

  static Order _copy(
    Order o, {
    LabeledValue? status,
    LabeledValue? escrow,
    DateTime? deliveredAt,
    DateTime? checkedInAt,
    bool? containerConfirmed,
  }) => Order(
    id: o.id,
    publicCode: o.publicCode,
    quantity: o.quantity,
    unitPrice: o.unitPrice,
    containerDiscount: o.containerDiscount,
    total: o.total,
    commissionRate: o.commissionRate,
    commissionAmount: o.commissionAmount,
    merchantNet: o.merchantNet,
    status: status ?? o.status,
    escrow: escrow ?? o.escrow,
    cardLast4: o.cardLast4,
    bringsContainer: o.bringsContainer,
    containerConfirmed: containerConfirmed ?? o.containerConfirmed,
    checkedInAt: checkedInAt ?? o.checkedInAt,
    checkInDistanceM: o.checkInDistanceM,
    deliveredAt: deliveredAt ?? o.deliveredAt,
    cancelledAt: o.cancelledAt,
    savedAmount: o.savedAmount,
    savedKg: o.savedKg,
    createdAt: o.createdAt,
    listing: o.listing,
    business: o.business,
    branch: o.branch,
  );

  static Order _make({
    required String id,
    required String code,
    required Listing listing,
    required int qty,
    bool container = false,
    LabeledValue status = _paid,
    LabeledValue escrow = _held,
    DateTime? createdAt,
    DateTime? deliveredAt,
    DateTime? checkedInAt,
  }) {
    final discount = container ? (listing.containerDiscount ?? 0) : 0.0;
    final total = listing.price * qty - discount;
    final commission = (total * 12).round() / 100;
    return Order(
      id: id,
      publicCode: code,
      quantity: qty,
      unitPrice: listing.price,
      containerDiscount: discount,
      total: total,
      commissionRate: 12,
      commissionAmount: commission,
      merchantNet: total - commission,
      status: status,
      escrow: escrow,
      cardLast4: '1111',
      bringsContainer: container,
      checkedInAt: checkedInAt,
      deliveredAt: deliveredAt,
      savedAmount: (listing.oldPrice ?? listing.price) * qty - total,
      savedKg: (listing.category?.defaultWeightKg ?? 0.8) * qty,
      createdAt: createdAt ?? _today(18, 20),
      listing: listing,
      business: MockData.lale,
      branch: MockData.laleBranch,
    );
  }

  static List<MerchantOrder> _seedOrders() {
    final pasta = MockData.listingById(MockIds.listing);
    final cheesecake = MockData.listingById('01MOCKLISTING0000000000005');
    final customer = MockData.customerOrders.firstWhere((o) => o.id == MockIds.order);
    _pins[customer.id] = customer.pinCode ?? '4829';
    _qrs[customer.id] = customer.qrToken ?? 'gs-mock-qr-7K2M';
    _pins['01MOCKORDER000000000000M02'] = '2580';
    _qrs['01MOCKORDER000000000000M02'] = 'gs-mock-qr-4MKC';
    _pins['01MOCKORDER000000000000M03'] = '3690';
    _qrs['01MOCKORDER000000000000M03'] = 'gs-mock-qr-8ZAP';

    MerchantOrder mo(Order o, String name, {bool checkedIn = false}) => MerchantOrder(
      order: o,
      customerName: name,
      pickupStart: o.listing?.pickupStart,
      pickupEnd: o.listing?.pickupEnd,
      isCheckedIn: checkedIn,
    );

    return [
      mo(_copy(customer, checkedInAt: _today(20, 9)), 'Elif Y.', checkedIn: true),
      mo(
        _make(id: '01MOCKORDER000000000000M02', code: 'GS-4MKC', listing: cheesecake, qty: 4, container: true),
        'Mert K.',
      ),
      mo(_make(id: '01MOCKORDER000000000000M03', code: 'GS-8ZAP', listing: cheesecake, qty: 1), 'Zeynep A.'),
      mo(
        _make(
          id: '01MOCKORDER000000000000M04',
          code: 'GS-2TQB',
          listing: cheesecake,
          qty: 2,
          status: _delivered,
          escrow: _released,
          createdAt: _today(17, 40),
          deliveredAt: _today(20, 15),
          checkedInAt: _today(20, 11),
        ),
        'Burak T.',
        checkedIn: true,
      ),
      mo(
        _make(
          id: '01MOCKORDER000000000000M05',
          code: 'GS-9HNR',
          listing: pasta,
          qty: 1,
          status: _noShow,
          escrow: _released,
          createdAt: _today(18).subtract(const Duration(days: 2)),
        ),
        'Kerem S.',
      ),
    ];
  }

  static List<MerchantListing> _seedListings() {
    final own = MockData.listings.where((l) => l.business?.id == MockIds.business).toList();
    final past = Listing(
      id: '01MOCKLISTING00000000000P1',
      type: const LabeledValue('surprise', 'Sürpriz paket'),
      title: 'Sürpriz pastane kutusu',
      oldPrice: 300,
      price: 150,
      discountPercent: 50,
      stock: 0,
      soldCount: 4,
      pickupStart: _today(20, 30).subtract(const Duration(days: 1)),
      pickupEnd: _today(21, 30).subtract(const Duration(days: 1)),
      status: const LabeledValue('expired', 'Süresi doldu'),
      isPurchasable: false,
      category: MockData.categories.first,
      branch: MockData.laleBranch,
      business: MockData.lale,
    );
    return [
      for (final l in [...own, past]) _toMerchant(l),
    ];
  }

  static MerchantListing _toMerchant(Listing l) {
    final open = (_ordersState ?? const <MerchantOrder>[])
        .where((o) => o.isPending && o.order.listing?.id == l.id)
        .fold<int>(0, (s, o) => s + o.order.quantity);
    final committed = l.soldCount + open;
    return MerchantListing(
      listing: l,
      totalStock: l.stock + committed,
      committedQuantity: committed,
      openOrderCount: (_ordersState ?? const <MerchantOrder>[])
          .where((o) => o.isPending && o.order.listing?.id == l.id)
          .length,
      isLocked: committed > 0,
      pricing: _pricing(l.price, l.pickupStart),
    );
  }

  static ListingPricing _pricing(double price, DateTime start) {
    final commission = (price * 12).round() / 100;
    return ListingPricing(
      commissionRate: 12,
      commissionPerUnit: commission,
      merchantNetPerUnit: price - commission,
      cancelDeadline: start.subtract(const Duration(hours: 1)),
    );
  }

  Future<void> _wait() => Future<void>.delayed(latency);

  static bool _isPast(MerchantListing m) =>
      m.listing.status.value != 'active' || m.listing.pickupEnd.isBefore(DateTime.now());

  // ---------------- Özet / siparişler ----------------

  @override
  Future<MerchantSummary> summary() async {
    await _wait();
    final pending = _orders.where((o) => o.isPending).toList()
      ..sort((a, b) => (b.isCheckedIn ? 1 : 0) - (a.isCheckedIn ? 1 : 0));
    final today = DateTime.now();
    bool isToday(DateTime? d) => d != null && d.year == today.year && d.month == today.month && d.day == today.day;
    final earned = _orders.where(
      (o) => (o.status == 'delivered' && isToday(o.order.deliveredAt)) || (o.status == 'no_show' && isToday(o.end)),
    );
    final todayListings = _listings.where((m) => isToday(m.listing.pickupStart) && m.listing.status.value != 'removed');
    return MerchantSummary(
      business: MockData.lale,
      date: today,
      net: earned.fold(0, (s, o) => s + o.order.merchantNet),
      gross: earned.fold(0, (s, o) => s + o.order.total),
      commission: earned.fold(0, (s, o) => s + o.order.commissionAmount),
      pendingCount: pending.length,
      soldCount: todayListings.fold(0, (s, m) => s + m.committedQuantity),
      totalCount: todayListings.fold(0, (s, m) => s + m.totalStock),
      pendingOrders: pending.take(3).toList(),
      todayListings: todayListings.map((m) => m.listing).toList(),
      todaySold: {for (final m in todayListings) m.id: (m.committedQuantity, m.totalStock)},
    );
  }

  static bool _inTab(MerchantOrder o, String tab) => switch (tab) {
    'pending' => o.status == 'paid',
    'delivered' => o.status == 'delivered',
    'no_show' => o.status == 'no_show',
    'disputed' => o.status == 'disputed' || o.merchantWarned,
    _ => true,
  };

  static bool _inRange(MerchantOrder o, String range) {
    final now = DateTime.now();
    final d = o.start ?? o.order.createdAt;
    return switch (range) {
      'today' => d.year == now.year && d.month == now.month && d.day == now.day,
      'week' => now.difference(d).inDays < 7,
      _ => true,
    };
  }

  @override
  Future<CountedPage<MerchantOrder>> orders({
    required String tab,
    String range = 'all',
    String? branchId,
    int page = 1,
  }) async {
    await _wait();
    final ranged = _orders.where((o) => _inRange(o, range)).toList();
    final list = ranged.where((o) => _inTab(o, tab)).toList();
    if (tab == 'pending') list.sort((a, b) => (b.isCheckedIn ? 1 : 0) - (a.isCheckedIn ? 1 : 0));
    return CountedPage(
      page: Paginated.slice(list, page: page),
      counts: {
        for (final t in ['pending', 'delivered', 'no_show', 'disputed']) t: ranged.where((o) => _inTab(o, t)).length,
      },
    );
  }

  @override
  Future<MerchantOrder> order(String id) async {
    await _wait();
    return _orders.firstWhere(
      (o) => o.id == id,
      orElse: () => throw const ApiException(
        message: 'Aradığınız kayıt bulunamadı.',
        code: ApiErrorCode.notFound,
        statusCode: 404,
      ),
    );
  }

  MerchantOrder _find({String? qrToken, String? pinCode, String? orderId}) {
    if (qrToken != null) {
      final id = _qrs.entries.where((e) => e.value == qrToken.trim()).map((e) => e.key).firstOrNull;
      if (id == null) throw _invalid(null);
      return _check(_orders.firstWhere((o) => o.id == id));
    }
    final pin = (pinCode ?? '').trim();
    if (orderId != null) {
      final o = _orders.firstWhere((o) => o.id == orderId, orElse: () => throw _invalid(null));
      if ((_attempts[orderId] ?? 0) >= 5) throw _locked();
      if (_pins[orderId] != pin) {
        final used = (_attempts[orderId] ?? 0) + 1;
        _attempts[orderId] = used;
        if (used >= 5) throw _locked();
        throw _invalid(5 - used);
      }
      return _check(o);
    }
    if (_looseAttempts >= 5) throw _locked();
    final id = _pins.entries.where((e) => e.value == pin).map((e) => e.key).firstOrNull;
    if (id == null) {
      _looseAttempts++;
      if (_looseAttempts >= 5) throw _locked();
      throw _invalid(null);
    }
    return _check(_orders.firstWhere((o) => o.id == id));
  }

  static MerchantOrder _check(MerchantOrder o) {
    switch (o.status) {
      case 'paid':
        return o;
      case 'delivered':
        throw ApiException(
          message: "Bu sipariş ${Fmt.time(o.order.deliveredAt ?? DateTime.now())}'de teslim edildi.",
          code: 'already_delivered',
          statusCode: 409,
        );
      case 'cancelled' || 'refunded':
        throw const ApiException(
          message: 'Bu sipariş iptal edildi, teslim etme.',
          code: 'order_cancelled',
          statusCode: 409,
        );
      default:
        throw const ApiException(message: 'Bu sipariş artık teslim beklemiyor.', code: 'not_active', statusCode: 409);
    }
  }

  static ApiException _invalid(int? left) => ApiException(
    message: 'Kod geçersiz. Müşteriden kodu tekrar iste.',
    code: 'invalid_code',
    statusCode: 422,
    extra: {'attempts_left': ?left},
  );

  static ApiException _locked() =>
      const ApiException(message: 'Çok fazla hatalı deneme. Lütfen QR ile okut.', code: 'pin_locked', statusCode: 423);

  @override
  Future<MerchantOrder> verifyDelivery({String? qrToken, String? pinCode, String? orderId}) async {
    await _wait();
    return _find(qrToken: qrToken, pinCode: pinCode, orderId: orderId);
  }

  @override
  Future<MerchantOrder> deliver({
    String? qrToken,
    String? pinCode,
    String? orderId,
    bool containerConfirmed = true,
  }) async {
    await _wait();
    final o = _find(qrToken: qrToken, pinCode: pinCode, orderId: orderId);
    final updated = o.copyWith(
      order: _copy(
        o.order,
        status: _delivered,
        escrow: _released,
        deliveredAt: DateTime.now(),
        containerConfirmed: o.order.bringsContainer ? containerConfirmed : null,
      ),
    );
    _replaceOrder(updated);
    return updated;
  }

  static void _replaceOrder(MerchantOrder o) {
    final i = _orders.indexWhere((x) => x.id == o.id);
    if (i >= 0) _orders[i] = o;
  }

  @override
  Future<MerchantOrder> rateCustomer(String orderId, {required int score, String? comment}) async {
    await _wait();
    final o = _orders.firstWhere((x) => x.id == orderId);
    if (o.rating != null) {
      throw const ApiException(message: 'Bu siparişi zaten puanladın.', code: 'already_rated', statusCode: 409);
    }
    if (o.status != 'delivered' && o.status != 'no_show') {
      throw const ApiException(message: 'Bu sipariş henüz puanlanamaz.', code: 'not_rateable', statusCode: 409);
    }
    final updated = o.copyWith(
      rating: CustomerRating(score: score, comment: comment),
    );
    _replaceOrder(updated);
    return updated;
  }

  // ---------------- İlanlar ----------------

  @override
  Future<CountedPage<MerchantListing>> listings({String status = 'active', int page = 1}) async {
    await _wait();
    final all = _listings.map((m) => _toMerchant(m.listing)).toList();
    final active = all.where((m) => !_isPast(m)).toList();
    final past = all.where(_isPast).toList();
    final list = switch (status) {
      'past' => past,
      'all' => all,
      _ => active,
    };
    return CountedPage(
      page: Paginated.slice(list, page: page),
      counts: {'active': active.length, 'past': past.length},
    );
  }

  @override
  Future<ListingResult> listing(String id) async {
    await _wait();
    final m = _listings.firstWhere(
      (m) => m.id == id,
      orElse: () => throw const ApiException(
        message: 'Aradığınız kayıt bulunamadı.',
        code: ApiErrorCode.notFound,
        statusCode: 404,
      ),
    );
    return ListingResult(listing: _toMerchant(m.listing), warnings: _warnings(m.listing.pickupStart));
  }

  static List<String> _warnings(DateTime start) => start.difference(DateTime.now()).inMinutes < 60
      ? const ['Teslim 1 saatten kısa sürede başlıyor; müşteriler bu siparişi iptal edemeyecek.']
      : const [];

  /// Sunucu kurallarının (§5 POST /merchant/listings) mock karşılığı.
  static void _validate(ListingDraft d, {bool requirePhoto = true}) {
    final errors = <String, String>{};
    if (requirePhoto && d.photoCount == 0) errors['photos'] = 'En az bir fotoğraf ekle.';
    if (d.title.trim().length < 3) errors['title'] = 'Ürün adını yaz.';
    if (d.price == null) {
      errors['price'] = 'Fiyatı yaz.';
    } else if (d.price! <= 0) {
      errors['price'] = "Fiyat 0'dan büyük olmalı.";
    }
    if (d.oldPrice != null && d.price != null && d.oldPrice! <= d.price!) {
      errors['old_price'] = 'Eski fiyat, satış fiyatından yüksek olmalı.';
    }
    if (!d.pickupEnd.isAfter(d.pickupStart)) {
      errors['pickup_end'] = 'Bitiş saati başlangıçtan sonra olmalı.';
    } else if (d.pickupEnd.isBefore(DateTime.now())) {
      errors['pickup_end'] = 'Teslim aralığı geçmiş bir saat olamaz.';
    } else if (d.pickupEnd.difference(d.pickupStart) > const Duration(hours: 3)) {
      errors['pickup_end'] = 'Teslim aralığı en fazla 3 saat olabilir.';
    }
    if (errors.isNotEmpty) {
      throw ApiException(
        message: errors.values.first,
        code: ApiErrorCode.validationFailed,
        statusCode: 422,
        fieldErrors: errors,
      );
    }
  }

  static Listing _fromDraft(ListingDraft d, {required String id, Listing? base}) {
    final cat = MockData.categories.where((c) => c.id == d.category).firstOrNull;
    final sold = base == null ? 0 : base.soldCount;
    return Listing(
      id: id,
      type: d.type == 'surprise'
          ? const LabeledValue('surprise', 'Sürpriz paket')
          : const LabeledValue('product', 'Belli ürün'),
      title: d.title.trim(),
      description: d.description,
      photos: [...d.remotePhotos, ...d.localPhotos],
      oldPrice: d.oldPrice,
      price: d.price ?? 0,
      discountPercent: d.oldPrice == null || d.price == null ? null : (100 - d.price! / d.oldPrice! * 100).round(),
      stock: (d.stock - sold).clamp(0, 999),
      soldCount: sold,
      pickupStart: d.pickupStart,
      pickupEnd: d.pickupEnd,
      allergens: [
        for (final a in d.allergens) kAllergens.firstWhere((x) => x.value == a, orElse: () => LabeledValue(a, a)),
      ],
      expiresOn: d.expiresOn,
      containerDiscount: d.containerDiscount,
      containsPackaged: d.containsPackaged,
      sttConfirmed: d.sttConfirmed,
      status: const LabeledValue('active', 'Yayında'),
      category: cat,
      branch: MockData.laleBranch,
      business: MockData.lale,
      createdAt: base?.createdAt ?? DateTime.now(),
    );
  }

  @override
  Future<ListingResult> createListing(ListingDraft draft) async {
    await _wait();
    _validate(draft);
    final l = _fromDraft(draft, id: '01MOCKLISTINGNEW00000000${_seq++}');
    final m = _toMerchant(l);
    _listings.insert(0, m);
    return ListingResult(listing: m, warnings: _warnings(l.pickupStart));
  }

  @override
  Future<ListingResult> updateListing(String id, ListingDraft draft) async {
    await _wait();
    _validate(draft);
    final i = _listings.indexWhere((m) => m.id == id);
    final base = i >= 0 ? _listings[i].listing : null;
    final m = _toMerchant(_fromDraft(draft, id: id, base: base));
    if (i >= 0) _listings[i] = m;
    return ListingResult(listing: m, warnings: _warnings(m.listing.pickupStart));
  }

  @override
  Future<ListingResult> removeListing(String id) async {
    await _wait();
    final i = _listings.indexWhere((m) => m.id == id);
    if (i < 0 || _isPast(_listings[i])) {
      throw const ApiException(message: 'Bu ilan zaten yayında değil.', code: 'listing_not_active', statusCode: 409);
    }
    final l = _listings[i].listing;
    var refunded = 0;
    for (final o in _orders.where((o) => o.isPending && o.order.listing?.id == id).toList()) {
      refunded++;
      _replaceOrder(
        o.copyWith(
          order: _copy(
            o.order,
            status: const LabeledValue('refunded', 'İade edildi', merchantLabel: 'İade edildi'),
            escrow: const LabeledValue('refunded', 'İade'),
          ),
        ),
      );
    }
    final removed = Listing(
      id: l.id,
      type: l.type,
      title: l.title,
      description: l.description,
      photos: l.photos,
      oldPrice: l.oldPrice,
      price: l.price,
      discountPercent: l.discountPercent,
      stock: l.stock,
      soldCount: l.soldCount,
      pickupStart: l.pickupStart,
      pickupEnd: l.pickupEnd,
      allergens: l.allergens,
      containerDiscount: l.containerDiscount,
      status: const LabeledValue('removed', 'Kaldırıldı'),
      isPurchasable: false,
      category: l.category,
      branch: l.branch,
      business: l.business,
      createdAt: l.createdAt,
    );
    _listings[i] = _toMerchant(removed);
    return ListingResult(listing: _listings[i], refundedOrders: refunded);
  }

  @override
  Future<ListingPreview> previewListing(ListingDraft draft) async {
    await _wait();
    _validate(draft, requirePhoto: false);
    final l = _fromDraft(draft, id: '');
    return ListingPreview(listing: l, pricing: _pricing(l.price, l.pickupStart), warnings: _warnings(l.pickupStart));
  }

  // ---------------- İşletme / şubeler ----------------

  static OwnBusiness get _business => _businessState ??= OwnBusiness(
    business: Business(
      id: MockData.lale.id,
      displayName: MockData.lale.displayName,
      description: MockData.lale.description,
      status: MockData.lale.status,
      rating: MockData.lale.rating,
      branches: const [MockData.laleBranch],
    ),
    legalName: 'Lale Pastacılık Gıda Ltd. Şti.',
    vkn: '6080412333',
    iban: 'TR330006100519786457841326',
    approvedAt: _today(10).subtract(const Duration(days: 20)),
    createdAt: _today(9).subtract(const Duration(days: 21)),
  );

  @override
  Future<OwnBusiness> business() async {
    await _wait();
    return _business;
  }

  static List<Branch> _toBranches(List<BranchInput> inputs) => [
    for (final b in inputs)
      Branch(
        id: b.serverId ?? '01MOCKBRANCHNEW000000000${_seq++}',
        name: b.name,
        address: b.address,
        district: b.district,
        phone: b.phone,
        workingHours: _blankToNull(b.workingHours),
        lat: b.lat,
        lng: b.lng,
      ),
  ];

  static String? _blankToNull(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

  @override
  Future<OwnBusiness> registerBusiness(BusinessRegistration reg) async {
    await Future<void>.delayed(latency * 2);
    if (reg.branches.isEmpty) {
      throw const ApiException(
        message: 'En az bir şube ekle.',
        code: ApiErrorCode.validationFailed,
        statusCode: 422,
        fieldErrors: {'branches': 'En az bir şube ekle.'},
      );
    }
    _businessState = OwnBusiness(
      business: Business(
        id: '01MOCKBUSINESSNEW000000001',
        displayName: reg.displayName.trim(),
        status: const LabeledValue('pending', 'Onay bekliyor'),
        branches: _toBranches(reg.branches),
      ),
      legalName: reg.legalName,
      vkn: reg.vkn,
      iban: reg.iban.replaceAll(' ', ''),
      createdAt: DateTime.now(),
    );
    return _businessState!;
  }

  @override
  Future<OwnBusiness> updateBusiness(BusinessRegistration reg) async {
    await _wait();
    final b = _business;
    _businessState = OwnBusiness(
      business: Business(
        id: b.id,
        displayName: reg.displayName.trim(),
        logoUrl: reg.logoPath ?? b.business.logoUrl,
        coverUrl: reg.coverPath ?? b.business.coverUrl,
        description: b.business.description,
        status: b.business.status.value == 'rejected'
            ? const LabeledValue('pending', 'Onay bekliyor')
            : b.business.status,
        rating: b.business.rating,
        branches: b.branches,
      ),
      legalName: reg.legalName,
      vkn: reg.vkn,
      iban: reg.iban.replaceAll(' ', ''),
      createdAt: b.createdAt,
      approvedAt: b.approvedAt,
    );
    return _businessState!;
  }

  @override
  Future<OwnBusiness> updateBusinessInfo(BusinessInfoUpdate update) async {
    await _wait();
    final b = _business.business;
    final name = update.displayName?.trim();
    if (name != null && (name.length < 2 || name.length > 120)) {
      throw const ApiException(
        message: 'Müşterilerin göreceği işletme adını yaz.',
        code: ApiErrorCode.validationFailed,
        statusCode: 422,
        fieldErrors: {'display_name': 'Müşterilerin göreceği işletme adını yaz.'},
      );
    }
    _setBusiness(
      Business(
        id: b.id,
        displayName: name ?? b.displayName,
        logoUrl: update.logoPath ?? b.logoUrl,
        coverUrl: update.coverPath ?? b.coverUrl,
        description: update.description == null ? b.description : _blankToNull(update.description),
        status: b.status,
        rating: b.rating,
        branches: b.branches,
      ),
    );
    return _businessState!;
  }

  void _setBusiness(Business business) {
    final b = _business;
    _businessState = OwnBusiness(
      business: business,
      legalName: b.legalName,
      vkn: b.vkn,
      iban: b.iban,
      rejectionReason: b.rejectionReason,
      createdAt: b.createdAt,
      approvedAt: b.approvedAt,
    );
  }

  void _setBranches(List<Branch> branches) {
    final b = _business.business;
    _setBusiness(
      Business(
        id: b.id,
        displayName: b.displayName,
        logoUrl: b.logoUrl,
        coverUrl: b.coverUrl,
        description: b.description,
        status: b.status,
        rating: b.rating,
        branches: branches,
      ),
    );
  }

  @override
  Future<Branch> createBranch(BranchInput input) async {
    await _wait();
    final branch = _toBranches([input]).first;
    _setBranches([..._business.branches, branch]);
    return branch;
  }

  @override
  Future<Branch> updateBranch(String id, BranchInput input) async {
    await _wait();
    final branch = Branch(
      id: id,
      name: input.name,
      address: input.address,
      district: input.district,
      phone: input.phone,
      workingHours: _blankToNull(input.workingHours),
      lat: input.lat,
      lng: input.lng,
    );
    _setBranches([for (final b in _business.branches) b.id == id ? branch : b]);
    return branch;
  }

  @override
  Future<void> deleteBranch(String id) async {
    await _wait();
    if (_business.branches.length <= 1) {
      throw const ApiException(message: 'En az bir şube kalmalı.', code: 'last_branch', statusCode: 409);
    }
    // Demo: ilk (Cihangir) şubenin ilanları ve siparişleri var.
    if (id == MockData.laleBranch.id) {
      throw const ApiException(
        message: 'Bu şubenin ilanı ya da siparişi var; silinemez.',
        code: 'branch_in_use',
        statusCode: 409,
      );
    }
    _setBranches(_business.branches.where((b) => b.id != id).toList());
  }
}
