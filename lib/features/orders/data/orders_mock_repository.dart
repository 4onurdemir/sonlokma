import 'dart:math' as math;

import '../../../core/api/api_exception.dart';
import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import 'orders_repository.dart';

/// Bellekte sipariş akışı: test kartı 4111… başarılı, 4000 0000 0000 0002 red; QR yalnız teslim aralığında;
/// check-in 150 m eşiği; iptal aralıktan 1 saat öncesine kadar. Idempotency-Key aynıysa aynı sipariş döner.
class MockOrdersRepository implements OrdersRepository {
  MockOrdersRepository({this.latency = const Duration(milliseconds: 450), DateTime Function()? clock})
    : _now = clock ?? DateTime.now {
    _seed();
  }

  final Duration latency;
  final DateTime Function() _now;

  static const declinedCard = '4000000000000002';
  static const checkInRadiusM = 150;
  static const cancelWindow = Duration(hours: 1);
  static const noShowThreshold = 3;

  final List<_MockOrder> _orders = [];
  final Map<String, int> _stock = {};
  final Map<String, String> _idempotency = {}; // anahtar → sipariş id
  final Set<String> _reports = {};
  int _seq = 0;

  void _seed() {
    final now = _now();
    for (final l in MockData.listings) {
      _stock[l.id] = l.stock;
    }
    for (final o in MockData.customerOrders) {
      _orders.add(_MockOrder(o, o.listing?.pickupStart ?? now, o.listing?.pickupEnd ?? now));
    }
    // Demo: teslim aralığı şu an açık bir sipariş (QR + kod görünür, Dükkândayım aktif).
    final croissant = MockData.listingById('01MOCKLISTING0000000000004');
    final start = now.subtract(const Duration(minutes: 10));
    _orders.add(
      _MockOrder(
        Order(
          id: '01MOCKORDER000000000000003',
          publicCode: 'GS-5T8R',
          quantity: 1,
          unitPrice: croissant.price,
          total: croissant.price,
          commissionRate: 12,
          commissionAmount: croissant.price * .12,
          merchantNet: croissant.price * .88,
          status: _paid,
          escrow: _held,
          cardLast4: '1111',
          savedAmount: (croissant.oldPrice ?? croissant.price) - croissant.price,
          savedKg: 0.8,
          createdAt: now.subtract(const Duration(hours: 2)),
          listing: croissant,
          business: croissant.business,
          branch: croissant.branch,
          qrToken: 'gs-mock-qr-5T8R',
          pinCode: '2604',
        ),
        start,
        start.add(const Duration(hours: 1)),
      ),
    );
    // Geçmiş: gelmedin.
    final firin = MockData.listingById('01MOCKLISTING0000000000002');
    final dayAgo = now.subtract(const Duration(days: 3));
    _orders.add(
      _MockOrder(
        Order(
          id: '01MOCKORDER000000000000004',
          publicCode: 'GS-2H6Q',
          quantity: 1,
          unitPrice: firin.price,
          total: firin.price,
          commissionRate: 12,
          status: const LabeledValue('no_show', 'Gelmedin', merchantLabel: 'Gelmedi'),
          escrow: const LabeledValue('released', 'Serbest'),
          cardLast4: '1111',
          createdAt: dayAgo,
          listing: firin,
          business: firin.business,
          branch: firin.branch,
        ),
        dayAgo.add(const Duration(hours: 3)),
        dayAgo.add(const Duration(hours: 4)),
        noShowCount: 1,
      ),
    );
  }

  static const _paid = LabeledValue('paid', 'Teslim bekliyor', merchantLabel: 'Bekleyen');
  static const _held = LabeledValue('held', 'Emanette');

  Future<void> _wait() => latency == Duration.zero ? Future.value() : Future<void>.delayed(latency);

  _MockOrder _find(String id) => _orders.firstWhere(
    (o) => o.order.id == id,
    orElse: () => throw const ApiException(message: 'Aradığınız kayıt bulunamadı.', code: 'not_found', statusCode: 404),
  );

  CustomerOrder _view(_MockOrder m) {
    final now = _now();
    final paid = m.order.status.value == 'paid';
    final inWindow = paid && !now.isBefore(m.start) && now.isBefore(m.end);
    final deadline = m.start.subtract(cancelWindow);
    return CustomerOrder(
      order: m.order,
      pickupStart: m.start,
      pickupEnd: m.end,
      qrVisible: inWindow,
      qrAvailableAt: m.start,
      qrToken: inWindow ? m.order.qrToken : null,
      pinCode: inWindow ? m.order.pinCode : null,
      cancelDeadline: deadline,
      canCancel: paid && !now.isAfter(deadline),
      canCheckIn: inWindow && m.order.checkedInAt == null,
      rating: m.rating,
      noShow: m.order.status.value == 'no_show' ? NoShowInfo(count: m.noShowCount, threshold: noShowThreshold) : null,
    );
  }

  @override
  Future<Paginated<CustomerOrder>> myOrders({required bool active, int page = 1}) async {
    await _wait();
    bool isActive(_MockOrder m) => const {'paid', 'disputed'}.contains(m.order.status.value);
    final list = _orders.where((m) => isActive(m) == active).toList()
      ..sort((a, b) => active ? a.start.compareTo(b.start) : b.order.createdAt.compareTo(a.order.createdAt));
    return Paginated.slice(list.map(_view).toList(), page: page);
  }

  @override
  Future<CustomerOrder> order(String id) async {
    await _wait();
    return _view(_find(id));
  }

  @override
  Future<CustomerOrder> placeOrder(PlaceOrderInput input, {required String idempotencyKey}) async {
    await Future<void>.delayed(latency * 3);
    final replay = _idempotency[idempotencyKey];
    if (replay != null) return _view(_find(replay));

    final errors = <String, String>{};
    if (!input.allergenConsent) errors['allergen_consent'] = 'Devam etmek için onay kutusunu işaretle.';
    final digits = input.cardNumber.replaceAll(RegExp(r'[\s-]'), '');
    if (!RegExp(r'^\d{16}$').hasMatch(digits)) errors['card_number'] = 'Kart numarası 16 haneli olmalı.';
    if (!RegExp(r'^\d{3}$').hasMatch(input.cardCvc)) errors['card_cvc'] = 'CVC 3 haneli olmalı.';
    if (input.cardHolder.trim().isEmpty) errors['card_holder'] = 'Kart üzerindeki adı yaz.';
    final exp = RegExp(r'^(\d{2})/(\d{2}|\d{4})$').firstMatch(input.cardExpiry);
    if (exp == null) {
      errors['card_expiry'] = 'Son kullanma tarihini AA/YY biçiminde yaz.';
    } else {
      final month = int.parse(exp.group(1)!);
      var year = int.parse(exp.group(2)!);
      if (year < 100) year += 2000;
      final now = _now();
      if (month < 1 || month > 12) {
        errors['card_expiry'] = 'Son kullanma tarihini AA/YY biçiminde yaz.';
      } else if (!now.isBefore(DateTime(year, month + 1))) {
        errors['card_expiry'] = 'Kartın son kullanma tarihi geçmiş.';
      }
    }
    if (errors.isNotEmpty) {
      throw ApiException(
        message: errors.values.first,
        code: ApiErrorCode.validationFailed,
        statusCode: 422,
        fieldErrors: errors,
      );
    }

    final listing = MockData.listingById(input.listingId);
    final left = _stock[listing.id] ?? listing.stock;
    if (listing.status.value != 'active') {
      throw const ApiException(
        message: 'Bu ilan artık yayında değil.',
        code: OrderErrorCode.listingUnavailable,
        statusCode: 409,
      );
    }
    if (left <= 0) {
      throw const ApiException(
        message: 'Bu ilan sen ödeme yaparken tükendi. Ödemen alınmadı.',
        code: OrderErrorCode.outOfStock,
        statusCode: 409,
      );
    }
    if (input.quantity > left) {
      throw ApiException(
        message: 'Bu ilanda seçtiğin kadar ürün kalmadı. Ödemen alınmadı.',
        code: OrderErrorCode.insufficientStock,
        statusCode: 409,
        extra: {'available': left},
      );
    }
    if (digits == declinedCard) {
      throw const ApiException(message: 'Kart limiti yetersiz.', code: OrderErrorCode.cardDeclined, statusCode: 402);
    }

    _stock[listing.id] = left - input.quantity;
    _seq++;
    final container = input.bringsContainer ? (listing.containerDiscount ?? 0) : 0.0;
    final total = listing.price * input.quantity - container;
    final code = (1000 + _seq * 37).toRadixString(36).toUpperCase().padLeft(4, 'X');
    final id = '01MOCKNEWORDER${_seq.toString().padLeft(12, '0')}';
    final order = Order(
      id: id,
      publicCode: 'GS-$code',
      quantity: input.quantity,
      unitPrice: listing.price,
      containerDiscount: container,
      total: total,
      commissionRate: 12,
      commissionAmount: double.parse((total * .12).toStringAsFixed(2)),
      merchantNet: double.parse((total * .88).toStringAsFixed(2)),
      status: _paid,
      escrow: _held,
      cardLast4: digits.substring(12),
      bringsContainer: input.bringsContainer && container > 0,
      savedAmount: ((listing.oldPrice ?? listing.price) - listing.price) * input.quantity,
      savedKg: (listing.category?.defaultWeightKg ?? 0.8) * input.quantity,
      createdAt: _now(),
      listing: listing,
      business: listing.business,
      branch: listing.branch,
      qrToken: 'gs-mock-qr-$code',
      pinCode: (1000 + math.Random().nextInt(9000)).toString(),
    );
    final m = _MockOrder(order, listing.pickupStart, listing.pickupEnd);
    _orders.add(m);
    _idempotency[idempotencyKey] = id;
    return _view(m);
  }

  @override
  Future<CustomerOrder> cancel(String id) async {
    await _wait();
    final m = _find(id);
    final view = _view(m);
    if (!view.isPaid) {
      throw const ApiException(
        message: 'Bu sipariş iptal edilemez.',
        code: OrderErrorCode.notCancellable,
        statusCode: 409,
      );
    }
    if (!view.canCancel) {
      throw const ApiException(
        message: 'İptal süresi doldu. Bu sipariş artık iptal edilemez.',
        code: OrderErrorCode.cancelWindowClosed,
        statusCode: 409,
      );
    }
    final lid = m.order.listing?.id;
    if (lid != null) _stock[lid] = (_stock[lid] ?? 0) + m.order.quantity;
    m.order = _copy(
      m.order,
      status: const LabeledValue('cancelled', 'İptal edildi', merchantLabel: 'İptal edildi'),
      escrow: const LabeledValue('refunded', 'İade'),
      cancelledAt: _now(),
    );
    return _view(m);
  }

  @override
  Future<CustomerOrder> checkIn(String id, {required double lat, required double lng}) async {
    await _wait();
    final m = _find(id);
    final view = _view(m);
    if (!view.isPaid) {
      throw const ApiException(
        message: 'Bu sipariş artık teslim beklemiyor.',
        code: OrderErrorCode.notActive,
        statusCode: 409,
      );
    }
    if (!view.qrVisible) {
      throw const ApiException(
        message: 'Check-in yalnızca teslim aralığında yapılabilir.',
        code: OrderErrorCode.outsidePickupWindow,
        statusCode: 409,
      );
    }
    if (m.order.checkedInAt != null) return view; // ilk kayıt korunur
    final branch = m.order.branch;
    final distance = branch == null ? 0 : _distanceM(lat, lng, branch.lat, branch.lng).round();
    if (distance > checkInRadiusM) {
      final km = (distance / 1000).toStringAsFixed(1).replaceAll('.', ',');
      final approx = distance < 1000 ? '$distance m' : '$km km';
      throw ApiException(
        message: 'Dükkâna uzak görünüyorsun (yaklaşık $approx). Dükkâna varınca tekrar dene.',
        code: OrderErrorCode.tooFar,
        statusCode: 422,
        extra: {'distance_m': distance},
      );
    }
    m.order = _copy(m.order, checkedInAt: _now(), checkInDistanceM: distance);
    return _view(m);
  }

  @override
  Future<CustomerOrder> rate(String id, {required int foodScore, required int businessScore, String? comment}) async {
    await _wait();
    final m = _find(id);
    if (m.order.status.value != 'delivered') {
      throw const ApiException(
        message: 'Bu sipariş henüz puanlanamaz.',
        code: OrderErrorCode.notRateable,
        statusCode: 409,
      );
    }
    if (m.rating != null) {
      throw const ApiException(
        message: 'Bu siparişi zaten puanladın.',
        code: OrderErrorCode.alreadyRated,
        statusCode: 409,
      );
    }
    m.rating = OrderRating(foodScore: foodScore, businessScore: businessScore, comment: comment);
    return _view(m);
  }

  @override
  Future<void> report(ReportInput input) async {
    await _wait();
    if (input.reason == 'other' && (input.description?.trim().isEmpty ?? true)) {
      throw const ApiException(
        message: 'Kısaca ne olduğunu yaz.',
        code: ApiErrorCode.validationFailed,
        statusCode: 422,
        fieldErrors: {'description': 'Kısaca ne olduğunu yaz.'},
      );
    }
    final key = '${input.targetType}:${input.targetId}';
    if (!_reports.add(key)) {
      final what = input.targetType == 'listing' ? 'ilanı' : 'esnafı';
      throw ApiException(message: 'Bu $what zaten raporladın.', code: OrderErrorCode.alreadyReported, statusCode: 409);
    }
  }

  /// Demo/test yardımcısı: esnaf okuttu (M7.d tetiklenir).
  void markDelivered(String id) {
    final m = _find(id);
    m.order = _copy(
      m.order,
      status: const LabeledValue('delivered', 'Teslim alındı', merchantLabel: 'Teslim edildi'),
      escrow: const LabeledValue('released', 'Serbest'),
      deliveredAt: _now(),
    );
  }

  static double _distanceM(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371000.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.sin(dLng / 2) * math.sin(dLng / 2);
    return 2 * r * math.asin(math.sqrt(a));
  }

  static Order _copy(
    Order o, {
    LabeledValue? status,
    LabeledValue? escrow,
    DateTime? checkedInAt,
    int? checkInDistanceM,
    DateTime? deliveredAt,
    DateTime? cancelledAt,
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
    containerConfirmed: o.containerConfirmed,
    checkedInAt: checkedInAt ?? o.checkedInAt,
    checkInDistanceM: checkInDistanceM ?? o.checkInDistanceM,
    deliveredAt: deliveredAt ?? o.deliveredAt,
    cancelledAt: cancelledAt ?? o.cancelledAt,
    savedAmount: o.savedAmount,
    savedKg: o.savedKg,
    createdAt: o.createdAt,
    listing: o.listing,
    business: o.business,
    branch: o.branch,
    qrToken: o.qrToken,
    pinCode: o.pinCode,
  );
}

class _MockOrder {
  _MockOrder(this.order, this.start, this.end, {this.noShowCount = 0});
  Order order;
  final DateTime start;
  final DateTime end;
  OrderRating? rating;
  final int noShowCount;
}
