import '../../../core/models/domain.dart';

/// Esnaf ucu modelleri (sözleşme §5 Esnaf, §6 MerchantOrder/summary). Ortak şekiller `core/models/domain.dart`'ta.

/// Sözleşme §6 MerchantOrder: Order + müşteri kısa adı, teslim aralığı, check-in, kod kilidi, verilen puan.
/// `qr_token`/`pin_code` ASLA gelmez.
class MerchantOrder {
  const MerchantOrder({
    required this.order,
    required this.customerName,
    this.pickupStart,
    this.pickupEnd,
    this.isCheckedIn = false,
    this.pinLocked = false,
    this.merchantWarned = false,
    this.rating,
  });

  final Order order;
  final String customerName; // "Ayşe K."
  final DateTime? pickupStart;
  final DateTime? pickupEnd;
  final bool isCheckedIn;
  final bool pinLocked;
  final bool merchantWarned;
  final CustomerRating? rating;

  String get id => order.id;
  String get status => order.status.value;
  bool get isPending => status == 'paid';
  bool get isRateable => (status == 'delivered' || status == 'no_show') && rating == null;
  DateTime? get start => pickupStart ?? order.listing?.pickupStart;
  DateTime? get end => pickupEnd ?? order.listing?.pickupEnd;

  /// "Elif Y." → "EY"
  String get initials {
    final parts = customerName.replaceAll('.', '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.substring(0, 1);
    final last = parts.length > 1 ? parts.last.substring(0, 1) : '';
    return (first + last).toUpperCase();
  }

  MerchantOrder copyWith({Order? order, CustomerRating? rating}) => MerchantOrder(
    order: order ?? this.order,
    customerName: customerName,
    pickupStart: pickupStart,
    pickupEnd: pickupEnd,
    isCheckedIn: isCheckedIn,
    pinLocked: pinLocked,
    merchantWarned: merchantWarned,
    rating: rating ?? this.rating,
  );

  factory MerchantOrder.fromJson(Json j) => MerchantOrder(
    order: Order.fromJson(j),
    customerName: '${asJsonOrNull(j['customer'])?['name'] ?? ''}',
    pickupStart: asDateOrNull(j['pickup_start']),
    pickupEnd: asDateOrNull(j['pickup_end']),
    isCheckedIn: j['is_checked_in'] == true,
    pinLocked: j['pin_locked'] == true,
    merchantWarned: j['merchant_warned'] == true,
    rating: asJsonOrNull(j['rating']) == null ? null : CustomerRating.fromJson(asJsonOrNull(j['rating'])!),
  );
}

class CustomerRating {
  const CustomerRating({required this.score, this.comment});
  final int score;
  final String? comment;
  factory CustomerRating.fromJson(Json j) =>
      CustomerRating(score: asInt(j['customer_score']), comment: j['comment'] as String?);
}

/// `GET /merchant/summary` (E3).
class MerchantSummary {
  const MerchantSummary({
    this.business,
    this.date,
    this.net = 0,
    this.gross = 0,
    this.commission = 0,
    this.pendingCount = 0,
    this.soldCount = 0,
    this.totalCount = 0,
    this.pendingOrders = const [],
    this.todayListings = const [],
    this.todaySold = const {},
  });

  final Business? business;
  final DateTime? date;
  final double net;
  final double gross;
  final double commission;
  final int pendingCount;
  final int soldCount;
  final int totalCount;
  final List<MerchantOrder> pendingOrders;
  final List<Listing> todayListings;

  /// İlan kimliği → (`committed_quantity` = satılmış + teslim bekleyen, `total_stock` = ilana konan toplam adet).
  /// Yalnız sunucunun bu iki alanı gönderdiği satırlar için dolu (eski sunucuda boş → ekran eski hesaba düşer).
  final Map<String, (int, int)> todaySold;

  factory MerchantSummary.fromJson(Json j) {
    final e = asJsonOrNull(j['earnings']) ?? const {};
    final rows = asJsonList(j['today_listings']);
    return MerchantSummary(
      business: asJsonOrNull(j['business']) == null ? null : Business.fromJson(asJsonOrNull(j['business'])!),
      date: asDateOrNull(j['date']),
      net: asDouble(e['net']),
      gross: asDouble(e['gross']),
      commission: asDouble(e['commission']),
      pendingCount: asInt(j['pending_count']),
      soldCount: asInt(j['sold_count']),
      totalCount: asInt(j['total_count']),
      pendingOrders: asJsonList(j['pending_orders']).map(MerchantOrder.fromJson).toList(),
      todayListings: rows.map(Listing.fromJson).toList(),
      todaySold: {
        for (final r in rows)
          if (r['total_stock'] != null && r['committed_quantity'] != null)
            '${r['id']}': (asInt(r['committed_quantity']), asInt(r['total_stock'])),
      },
    );
  }
}

/// Sayfalı liste + sekme rozetleri (`counts`).
class CountedPage<T> {
  const CountedPage({required this.page, this.counts = const {}});
  final Paginated<T> page;
  final Map<String, int> counts;
  List<T> get items => page.items;
  int count(String key) => counts[key] ?? 0;
}

Map<String, int> parseCounts(Object? v) {
  final m = asJsonOrNull(v);
  if (m == null) return const {};
  return {for (final e in m.entries) e.key: asInt(e.value)};
}

/// `pricing` (MerchantListing / önizleme).
class ListingPricing {
  const ListingPricing({
    this.commissionRate = 12,
    this.commissionPerUnit = 0,
    this.merchantNetPerUnit = 0,
    this.cancelDeadline,
  });
  final double commissionRate;
  final double commissionPerUnit;
  final double merchantNetPerUnit;
  final DateTime? cancelDeadline;

  factory ListingPricing.fromJson(Json j) => ListingPricing(
    commissionRate: asDouble(j['commission_rate'], 12),
    commissionPerUnit: asDouble(j['commission_per_unit']),
    merchantNetPerUnit: asDouble(j['merchant_net_per_unit']),
    cancelDeadline: asDateOrNull(j['cancel_deadline']),
  );
}

/// Sözleşme §5 MerchantListing: Listing + toplam stok, satılan, bekleyen sipariş, kilit, fiyatlama.
class MerchantListing {
  const MerchantListing({
    required this.listing,
    this.totalStock = 0,
    this.committedQuantity = 0,
    this.openOrderCount = 0,
    this.isLocked = false,
    this.pricing,
  });

  final Listing listing;
  final int totalStock;
  final int committedQuantity;
  final int openOrderCount;
  final bool isLocked;
  final ListingPricing? pricing;

  String get id => listing.id;

  factory MerchantListing.fromJson(Json j) {
    final l = Listing.fromJson(j);
    return MerchantListing(
      listing: l,
      totalStock: asInt(j['total_stock'], l.stock + l.soldCount),
      committedQuantity: asInt(j['committed_quantity'], l.soldCount),
      openOrderCount: asInt(j['open_order_count']),
      isLocked: j['is_locked'] == true,
      pricing: asJsonOrNull(j['pricing']) == null ? null : ListingPricing.fromJson(asJsonOrNull(j['pricing'])!),
    );
  }
}

/// Tek kayıt ilan yanıtı + `meta.warnings` (+ kaldırmada `refunded_orders`).
class ListingResult {
  const ListingResult({required this.listing, this.warnings = const [], this.refundedOrders = 0});
  final MerchantListing listing;
  final List<String> warnings;
  final int refundedOrders;

  factory ListingResult.fromBody(Json body) {
    final meta = asJsonOrNull(body['meta']) ?? const {};
    return ListingResult(
      listing: MerchantListing.fromJson(asJsonOrNull(body['data']) ?? const {}),
      warnings: parseWarnings(meta['warnings']),
      refundedOrders: asInt(meta['refunded_orders']),
    );
  }
}

List<String> parseWarnings(Object? v) =>
    asJsonList(v).map((w) => '${w['message'] ?? ''}').where((m) => m.isNotEmpty).toList();

/// `POST /merchant/listings/preview` yanıtı.
class ListingPreview {
  const ListingPreview({required this.listing, this.pricing, this.warnings = const []});
  final Listing listing;
  final ListingPricing? pricing;
  final List<String> warnings;
}

/// E4 form verisi (oluştur / düzenle / önizle).
class ListingDraft {
  const ListingDraft({
    this.listingId,
    this.type = 'product',
    this.branchId,
    this.localPhotos = const [],
    this.remotePhotos = const [],
    this.title = '',
    this.price,
    this.oldPrice,
    this.stock = 1,
    required this.pickupStart,
    required this.pickupEnd,
    this.category,
    this.allergens = const [],
    this.expiresOn,
    this.containerDiscount,
    this.containsPackaged = false,
    this.sttConfirmed = false,
    this.description,
    this.sourceListingId,
    this.lockPricing = false,
    this.lockPickup = false,
  });

  final String? listingId; // düzenleme
  /// Satış başladı: fiyat, tip, şube gönderilmez (`listing_locked_fields`).
  final bool lockPricing;

  /// Bekleyen sipariş var: teslim aralığı gönderilmez (`listing_pickup_locked`).
  final bool lockPickup;
  final String type; // product | surprise
  final String? branchId;
  final List<String> localPhotos; // cihazdaki dosya yolları
  final List<String> remotePhotos; // kayıtlı ilanın URL'leri
  final String title;
  final double? price;
  final double? oldPrice;
  final int stock; // TOPLAM adet
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final String? category;
  final List<String> allergens; // kod ya da serbest metin
  final DateTime? expiresOn;
  final double? containerDiscount;
  final bool containsPackaged;
  final bool sttConfirmed;
  final String? description;
  final String? sourceListingId;

  bool get isEdit => listingId != null;
  int get photoCount => localPhotos.length + remotePhotos.length;

  /// Fotoğraf dışındaki alanlar (multipart ve önizleme JSON'u). Önizleme ucu oluşturma kurallarıyla
  /// çalışır (tip, fiyat, aralık zorunlu) → [preview] kilitli alanları da gönderir.
  Map<String, dynamic> fields({bool preview = false}) => {
    if (preview || !lockPricing) 'type': type,
    if (preview || !lockPricing) 'branch_id': ?branchId,
    'title': title.trim(),
    if (preview || !lockPricing) 'price': ?price,
    'old_price': ?oldPrice,
    'stock': stock,
    if (preview || !lockPickup) 'pickup_start': isoWithOffset(pickupStart),
    if (preview || !lockPickup) 'pickup_end': isoWithOffset(pickupEnd),
    'category': ?category,
    if (allergens.isNotEmpty) 'allergens': allergens,
    if (expiresOn != null) 'expires_on': ymd(expiresOn!),
    'container_discount': ?containerDiscount,
    'contains_packaged': containsPackaged,
    'stt_confirmed': sttConfirmed,
    if (description != null && description!.trim().isNotEmpty) 'description': description!.trim(),
    'source_listing_id': ?sourceListingId,
  };
}

/// `2026-11-28T20:00:00+03:00`
String isoWithOffset(DateTime t) {
  final l = t.toLocal();
  String two(int n) => n.abs().toString().padLeft(2, '0');
  final off = l.timeZoneOffset;
  final sign = off.isNegative ? '-' : '+';
  return '${l.year}-${two(l.month)}-${two(l.day)}T${two(l.hour)}:${two(l.minute)}:00'
      '$sign${two(off.inHours)}:${two(off.inMinutes.remainder(60))}';
}

String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Sözleşme §3 OwnBusiness.
class OwnBusiness {
  const OwnBusiness({
    required this.business,
    this.legalName,
    this.vkn,
    this.iban,
    this.taxPlateUrl,
    this.rejectionReason,
    this.approvedAt,
    this.createdAt,
  });

  final Business business;
  final String? legalName;
  final String? vkn;
  final String? iban;
  final String? taxPlateUrl;
  final String? rejectionReason;
  final DateTime? approvedAt;
  final DateTime? createdAt;

  String get id => business.id;
  String get displayName => business.displayName;
  List<Branch> get branches => business.branches;

  factory OwnBusiness.fromJson(Json j) => OwnBusiness(
    business: Business.fromJson(j),
    legalName: j['legal_name'] as String?,
    vkn: j['vkn'] as String?,
    iban: j['iban'] as String?,
    taxPlateUrl: j['tax_plate_url'] as String?,
    rejectionReason: j['rejection_reason'] as String?,
    approvedAt: asDateOrNull(j['approved_at']),
    createdAt: asDateOrNull(j['created_at']),
  );
}

/// E1.a şube formu verisi. `serverId` kayıtlı şubede dolu; `localId` taslak içinde kimlik.
class BranchInput {
  const BranchInput({
    required this.localId,
    this.serverId,
    required this.name,
    required this.address,
    this.district,
    this.phone,
    this.workingHours,
    required this.lat,
    required this.lng,
  });

  final String localId;
  final String? serverId;
  final String name;
  final String address;
  final String? district;
  final String? phone;
  final String? workingHours;
  final double lat;
  final double lng;

  Map<String, dynamic> fields() => {
    'name': name.trim(),
    'address': address.trim(),
    if (district != null && district!.trim().isNotEmpty) 'district': district!.trim(),
    if (phone != null && phone!.trim().isNotEmpty) 'phone': phone!.trim(),
    if (workingHours != null && workingHours!.trim().isNotEmpty) 'working_hours': workingHours!.trim(),
    'lat': lat,
    'lng': lng,
  };

  factory BranchInput.fromBranch(Branch b) => BranchInput(
    localId: b.id,
    serverId: b.id,
    name: b.name,
    address: b.address,
    district: b.district,
    phone: b.phone,
    workingHours: b.workingHours,
    lat: b.lat,
    lng: b.lng,
  );
}

/// E9.a "İşletme bilgileri": onaylı işletmede değişebilen alanlar. `null` = dokunma (gönderilmez);
/// [description] boş metin = açıklamayı sil.
class BusinessInfoUpdate {
  const BusinessInfoUpdate({this.displayName, this.description, this.logoPath, this.coverPath});

  final String? displayName;
  final String? description;
  final String? logoPath; // yeni seçilen dosya
  final String? coverPath;

  bool get isEmpty => displayName == null && description == null && logoPath == null && coverPath == null;
  bool get hasFiles => logoPath != null || coverPath != null;
}

/// E1 başvuru verisi (`POST /merchant/business` / düzeltmede `PATCH`).
class BusinessRegistration {
  const BusinessRegistration({
    required this.displayName,
    required this.legalName,
    required this.vkn,
    required this.iban,
    this.taxPlatePath,
    this.logoPath,
    this.coverPath,
    this.branches = const [],
  });

  final String displayName;
  final String legalName;
  final String vkn;
  final String iban; // boşluklu olabilir; gönderirken temizlenir
  final String? taxPlatePath; // yeni seçilen dosya
  final String? logoPath;
  final String? coverPath;
  final List<BranchInput> branches;

  Map<String, dynamic> fields() => {
    'display_name': displayName.trim(),
    'legal_name': legalName.trim(),
    'vkn': vkn.trim(),
    'iban': iban.replaceAll(' ', '').toUpperCase(),
  };
}

/// Sözlük §2 alerjen listesi.
const kAllergens = <LabeledValue>[
  LabeledValue('gluten', 'Gluten'),
  LabeledValue('milk', 'Süt'),
  LabeledValue('egg', 'Yumurta'),
  LabeledValue('tree_nuts', 'Fındık/ceviz'),
  LabeledValue('peanut', 'Yer fıstığı'),
  LabeledValue('sesame', 'Susam'),
  LabeledValue('soy', 'Soya'),
  LabeledValue('fish', 'Balık'),
  LabeledValue('crustaceans', 'Kabuklu deniz ürünü'),
  LabeledValue('mustard', 'Hardal'),
  LabeledValue('celery', 'Kereviz'),
  LabeledValue('sulphites', 'Sülfit'),
  LabeledValue('lupin', 'Acı bakla'),
  LabeledValue('molluscs', 'Yumuşakça'),
];
