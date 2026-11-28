/// Sözleşme §3 kaynak şekilleri (api-sozlesmesi.md). Birden çok feature kullandığı için core'da.
/// İlişkili nesneler (`business`, `branch`, `listing`, `category`) yalnız uç yüklediyse dolu gelir.
library;

import 'json.dart';
import 'labeled_value.dart';

export 'json.dart';
export 'labeled_value.dart';
export 'paginated.dart';

class FoodCategory {
  const FoodCategory({required this.id, required this.name, this.defaultWeightKg = 0.5});
  final String id; // = slug
  final String name;
  final double defaultWeightKg;

  factory FoodCategory.fromJson(Json j) => FoodCategory(
    id: '${j['id'] ?? j['slug']}',
    name: '${j['name']}',
    defaultWeightKg: asDouble(j['default_weight_kg'], 0.5),
  );
}

class Rating {
  const Rating({required this.average, required this.count});
  final double average;
  final int count;
  factory Rating.fromJson(Json j) => Rating(average: asDouble(j['average']), count: asInt(j['count']));
}

class Business {
  const Business({
    required this.id,
    required this.displayName,
    this.logoUrl,
    this.coverUrl,
    this.description,
    required this.status,
    this.rating,
    this.branches = const [],
  });

  final String id;
  final String displayName;
  final String? logoUrl;
  final String? coverUrl;
  final String? description; // tanıtım metni (≤500); eski backend'de yok → null
  final LabeledValue status; // pending | approved | rejected | suspended
  final Rating? rating;
  final List<Branch> branches;

  factory Business.fromJson(Json j) => Business(
    id: '${j['id']}',
    displayName: '${j['display_name'] ?? ''}',
    logoUrl: j['logo_url'] as String?,
    coverUrl: j['cover_url'] as String?,
    description: j['description'] as String?,
    status: LabeledValue.fromJson(j['status']),
    rating: asJsonOrNull(j['rating']) == null ? null : Rating.fromJson(asJsonOrNull(j['rating'])!),
    branches: asJsonList(j['branches']).map(Branch.fromJson).toList(),
  );
}

class Branch {
  const Branch({
    required this.id,
    required this.name,
    required this.address,
    this.district,
    this.phone,
    this.workingHours,
    required this.lat,
    required this.lng,
    this.business,
  });

  final String id;
  final String name;
  final String address;
  final String? district;
  final String? phone;
  final String? workingHours; // serbest metin (≤160); eski backend'de yok → null
  final double lat;
  final double lng;
  final Business? business;

  factory Branch.fromJson(Json j) => Branch(
    id: '${j['id']}',
    name: '${j['name'] ?? ''}',
    address: '${j['address'] ?? ''}',
    district: j['district'] as String?,
    phone: j['phone'] as String?,
    workingHours: j['working_hours'] as String?,
    lat: asDouble(j['lat']),
    lng: asDouble(j['lng']),
    business: asJsonOrNull(j['business']) == null ? null : Business.fromJson(asJsonOrNull(j['business'])!),
  );
}

class Listing {
  const Listing({
    required this.id,
    required this.type,
    required this.title,
    this.description,
    this.photos = const [],
    this.oldPrice,
    required this.price,
    this.discountPercent,
    required this.stock,
    this.soldCount = 0,
    required this.pickupStart,
    required this.pickupEnd,
    this.allergens = const [],
    this.expiresOn,
    this.containerDiscount,
    this.containsPackaged = false,
    this.sttConfirmed = false,
    required this.status,
    this.isPurchasable = true,
    this.distanceM,
    this.category,
    this.branch,
    this.business,
    this.createdAt,
  });

  final String id;
  final LabeledValue type; // product | surprise
  final String title;
  final String? description;
  final List<String> photos;
  final double? oldPrice;
  final double price;
  final int? discountPercent;
  final int stock; // KALAN adet
  final int soldCount;
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final List<LabeledValue> allergens;
  final DateTime? expiresOn;
  final double? containerDiscount;
  final bool containsPackaged;
  final bool sttConfirmed;
  final LabeledValue status; // active | sold_out | expired | removed
  final bool isPurchasable;
  final int? distanceM;
  final FoodCategory? category;
  final Branch? branch;
  final Business? business;
  final DateTime? createdAt;

  bool get isSurprise => type.value == 'surprise';
  bool get hasContainerDiscount => (containerDiscount ?? 0) > 0;

  factory Listing.fromJson(Json j) => Listing(
    id: '${j['id']}',
    type: LabeledValue.fromJson(j['type']),
    title: '${j['title'] ?? ''}',
    description: j['description'] as String?,
    photos: (j['photos'] as List? ?? const []).map((e) => '$e').toList(),
    oldPrice: asDoubleOrNull(j['old_price']),
    price: asDouble(j['price']),
    discountPercent: asIntOrNull(j['discount_percent']),
    stock: asInt(j['stock']),
    soldCount: asInt(j['sold_count']),
    pickupStart: asDate(j['pickup_start']),
    pickupEnd: asDate(j['pickup_end']),
    allergens: (j['allergens'] as List? ?? const []).map(LabeledValue.fromJson).toList(),
    expiresOn: asDateOrNull(j['expires_on']),
    containerDiscount: asDoubleOrNull(j['container_discount']),
    containsPackaged: j['contains_packaged'] == true,
    sttConfirmed: j['stt_confirmed'] == true,
    status: LabeledValue.fromJson(j['status']),
    isPurchasable: j['is_purchasable'] != false,
    distanceM: asIntOrNull(j['distance_m']),
    category: asJsonOrNull(j['category']) == null ? null : FoodCategory.fromJson(asJsonOrNull(j['category'])!),
    branch: asJsonOrNull(j['branch']) == null ? null : Branch.fromJson(asJsonOrNull(j['branch'])!),
    business: asJsonOrNull(j['business']) == null ? null : Business.fromJson(asJsonOrNull(j['business'])!),
    createdAt: asDateOrNull(j['created_at']),
  );
}

/// Sipariş. Müşteri ucunda (`CustomerOrder`) `qrToken` ve `pinCode` dolu; esnafa ASLA gelmez.
class Order {
  const Order({
    required this.id,
    required this.publicCode,
    required this.quantity,
    required this.unitPrice,
    this.containerDiscount = 0,
    required this.total,
    this.commissionRate = 0,
    this.commissionAmount = 0,
    this.merchantNet = 0,
    required this.status,
    required this.escrow,
    this.cardLast4,
    this.bringsContainer = false,
    this.containerConfirmed,
    this.checkedInAt,
    this.checkInDistanceM,
    this.deliveredAt,
    this.cancelledAt,
    this.savedAmount = 0,
    this.savedKg = 0,
    required this.createdAt,
    this.listing,
    this.business,
    this.branch,
    this.qrToken,
    this.pinCode,
  });

  final String id;
  final String publicCode; // GS-7K2M
  final int quantity;
  final double unitPrice;
  final double containerDiscount;
  final double total;
  final double commissionRate;
  final double commissionAmount;
  final double merchantNet;
  final LabeledValue status; // paid | delivered | no_show | cancelled | disputed | refunded
  final LabeledValue escrow; // held | released | refunded
  final String? cardLast4;
  final bool bringsContainer;
  final bool? containerConfirmed;
  final DateTime? checkedInAt;
  final int? checkInDistanceM;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final double savedAmount;
  final double savedKg;
  final DateTime createdAt;
  final Listing? listing;
  final Business? business;
  final Branch? branch;
  final String? qrToken;
  final String? pinCode;

  bool get isActive => status.value == 'paid';

  factory Order.fromJson(Json j) => Order(
    id: '${j['id']}',
    publicCode: '${j['public_code'] ?? ''}',
    quantity: asInt(j['quantity'], 1),
    unitPrice: asDouble(j['unit_price']),
    containerDiscount: asDouble(j['container_discount']),
    total: asDouble(j['total']),
    commissionRate: asDouble(j['commission_rate']),
    commissionAmount: asDouble(j['commission_amount']),
    merchantNet: asDouble(j['merchant_net']),
    status: LabeledValue.fromJson(j['status']),
    escrow: LabeledValue.fromJson(j['escrow']),
    cardLast4: j['card_last4'] as String?,
    bringsContainer: j['brings_container'] == true,
    containerConfirmed: j['container_confirmed'] as bool?,
    checkedInAt: asDateOrNull(j['checked_in_at']),
    checkInDistanceM: asIntOrNull(j['check_in_distance_m']),
    deliveredAt: asDateOrNull(j['delivered_at']),
    cancelledAt: asDateOrNull(j['cancelled_at']),
    savedAmount: asDouble(j['saved_amount']),
    savedKg: asDouble(j['saved_kg']),
    createdAt: asDate(j['created_at']),
    listing: asJsonOrNull(j['listing']) == null ? null : Listing.fromJson(asJsonOrNull(j['listing'])!),
    business: asJsonOrNull(j['business']) == null ? null : Business.fromJson(asJsonOrNull(j['business'])!),
    branch: asJsonOrNull(j['branch']) == null ? null : Branch.fromJson(asJsonOrNull(j['branch'])!),
    qrToken: j['qr_token'] as String?,
    pinCode: j['pin_code'] as String?,
  );
}

/// Sunucudaki iş kuralları (`GET /api/v1/settings/gun_sonu` → `data.values`). İstemci bu sayıları sabit yazmaz.
class BusinessRules {
  const BusinessRules({required this.commissionRate, required this.cancelWindowMinutes, required this.maxPickupHours});

  /// Komisyon yüzdesi (ör. 12).
  final double commissionRate;

  /// Ücretsiz iptal, teslim başlangıcından bu kadar dakika öncesine kadar.
  final int cancelWindowMinutes;

  /// Teslim aralığının en uzun süresi (saat).
  final int maxPickupHours;

  Duration get cancelWindow => Duration(minutes: cancelWindowMinutes);

  /// İptal penceresinin okunur hâli: 60 → "1 saat", 90 → "90 dakika".
  String get cancelWindowLabel =>
      cancelWindowMinutes % 60 == 0 ? '${cancelWindowMinutes ~/ 60} saat' : '$cancelWindowMinutes dakika';

  factory BusinessRules.fromJson(Json j) {
    final v = asJsonOrNull(j['values']) ?? j;
    return BusinessRules(
      commissionRate: asDouble(v['commission_rate']),
      cancelWindowMinutes: asInt(v['cancel_window_minutes']),
      maxPickupHours: asInt(v['max_pickup_hours']),
    );
  }
}
