import '../../../core/models/domain.dart';

/// Varsayılan şehir merkezi (konumsuz mod; seed veriler İAÜ Avcılar çevresinde).
const kDefaultCenterLat = 41.0040;
const kDefaultCenterLng = 28.7270;

/// Keşfet süzgeçleri (M2.a + M2.b + arama). Oturum boyunca hatırlanır.
class DiscoverFilters {
  const DiscoverFilters({
    this.radiusKm = defaultRadiusKm,
    this.minPrice,
    this.maxPrice,
    this.categoryIds = const {},
    this.type,
    this.containerDiscountOnly = false,
    this.sort = 'distance',
    this.search,
  });

  static const defaultRadiusKm = 3.0;

  final double radiusKm; // 0.5–10
  final double? minPrice;
  final double? maxPrice;
  final Set<String> categoryIds;
  final String? type; // product | surprise | null (hepsi)
  final bool containerDiscountOnly;
  final String sort; // distance | price_asc | price_desc | newest
  final String? search;

  /// "Filtrele" rozetindeki aktif filtre sayısı (sıralama ve arama sayılmaz).
  int get activeCount =>
      (radiusKm != defaultRadiusKm ? 1 : 0) +
      (minPrice != null || maxPrice != null ? 1 : 0) +
      (categoryIds.isNotEmpty ? 1 : 0) +
      (type != null ? 1 : 0) +
      (containerDiscountOnly ? 1 : 0);

  /// Süzgeçleri temizler; sıralama ve arama korunur.
  DiscoverFilters cleared() => DiscoverFilters(sort: sort, search: search);

  DiscoverFilters copyWith({
    double? radiusKm,
    double? Function()? minPrice,
    double? Function()? maxPrice,
    Set<String>? categoryIds,
    String? Function()? type,
    bool? containerDiscountOnly,
    String? sort,
    String? Function()? search,
  }) => DiscoverFilters(
    radiusKm: radiusKm ?? this.radiusKm,
    minPrice: minPrice != null ? minPrice() : this.minPrice,
    maxPrice: maxPrice != null ? maxPrice() : this.maxPrice,
    categoryIds: categoryIds ?? this.categoryIds,
    type: type != null ? type() : this.type,
    containerDiscountOnly: containerDiscountOnly ?? this.containerDiscountOnly,
    sort: sort ?? this.sort,
    search: search != null ? search() : this.search,
  );

  /// Sözleşme §5 `/listings` ve `/map/pins` ortak süzgeç parametreleri.
  Map<String, dynamic> filterQuery() => {
    if (categoryIds.isNotEmpty) 'category': (categoryIds.toList()..sort()).join(','),
    'type': type,
    'min_price': minPrice,
    'max_price': maxPrice,
    if (containerDiscountOnly) 'container_discount': 1,
    if (search != null && search!.trim().isNotEmpty) 'q': search!.trim(),
  };

  @override
  bool operator ==(Object other) =>
      other is DiscoverFilters &&
      other.radiusKm == radiusKm &&
      other.minPrice == minPrice &&
      other.maxPrice == maxPrice &&
      other.categoryIds.length == categoryIds.length &&
      other.categoryIds.containsAll(categoryIds) &&
      other.type == type &&
      other.containerDiscountOnly == containerDiscountOnly &&
      other.sort == sort &&
      other.search == search;

  @override
  int get hashCode => Object.hash(
    radiusKm,
    minPrice,
    maxPrice,
    Object.hashAllUnordered(categoryIds),
    type,
    containerDiscountOnly,
    sort,
    search,
  );
}

/// GET `/listings` sorgusu (M2). Konum yoksa konumsuz mod: yarıçap yok, `distance` → `newest`.
class NearbyQuery {
  const NearbyQuery({this.lat, this.lng, this.filters = const DiscoverFilters(), this.page = 1, this.perPage = 20});

  final double? lat;
  final double? lng;
  final DiscoverFilters filters;
  final int page;
  final int perPage;

  bool get hasLocation => lat != null && lng != null;

  String get effectiveSort => !hasLocation && filters.sort == 'distance' ? 'newest' : filters.sort;

  Map<String, dynamic> toQuery() => {
    if (hasLocation) ...{'lat': lat, 'lng': lng, 'radius_km': filters.radiusKm},
    ...filters.filterQuery(),
    'sort': effectiveSort,
    'page': page,
    'per_page': perPage,
  };
}

/// GET `/listings/route` sorgusu (M3).
class RouteQuery {
  const RouteQuery({
    required this.fromLat,
    required this.fromLng,
    required this.toLat,
    required this.toLng,
    this.corridorM = 1000,
    this.filters = const DiscoverFilters(sort: 'route'),
    this.page = 1,
    this.perPage = 50,
  });

  final double fromLat;
  final double fromLng;
  final double toLat;
  final double toLng;
  final int corridorM;
  final DiscoverFilters filters;
  final int page;
  final int perPage;

  Map<String, dynamic> toQuery() => {
    'from_lat': fromLat,
    'from_lng': fromLng,
    'to_lat': toLat,
    'to_lng': toLng,
    'corridor_m': corridorM,
    ...filters.filterQuery(),
    'sort': filters.sort == 'distance' ? 'route' : filters.sort,
    'page': page,
    'per_page': perPage,
  };
}

/// Sayfalı ilan sonucu + `meta.price_range` (fiyat kaydırıcısının sınırları).
class ListingSearchResult {
  const ListingSearchResult({required this.page, this.priceMin, this.priceMax});
  final Paginated<Listing> page;
  final double? priceMin;
  final double? priceMax;

  factory ListingSearchResult.fromJson(Json body) {
    final range = asJsonOrNull(asJsonOrNull(body['meta'])?['price_range']);
    return ListingSearchResult(
      page: Paginated.fromJson(body, Listing.fromJson),
      priceMin: asDoubleOrNull(range?['min']),
      priceMax: asDoubleOrNull(range?['max']),
    );
  }
}

/// Harita pini = şube (GET `/map/pins`).
class MapPin {
  const MapPin({
    required this.branch,
    required this.business,
    required this.activeListingCount,
    this.distanceM,
    this.previewListings = const [],
  });

  final Branch branch;
  final Business business;
  final int activeListingCount;
  final int? distanceM;
  final List<Listing> previewListings;

  int get moreCount => (activeListingCount - previewListings.length).clamp(0, 999);

  factory MapPin.fromJson(Json j) => MapPin(
    branch: Branch.fromJson(j),
    business: Business.fromJson(asJsonOrNull(j['business']) ?? const {}),
    activeListingCount: asInt(j['active_listing_count']),
    distanceM: asIntOrNull(j['distance_m']),
    previewListings: asJsonList(j['preview_listings']).map(Listing.fromJson).toList(),
  );
}

class MapPinsResult {
  const MapPinsResult({required this.pins, this.businessCount = 0, this.listingCount = 0});
  final List<MapPin> pins;
  final int businessCount;
  final int listingCount;

  factory MapPinsResult.fromJson(Json body) {
    final meta = asJsonOrNull(body['meta']) ?? const {};
    final pins = asJsonList(body['data']).map(MapPin.fromJson).toList();
    return MapPinsResult(
      pins: pins,
      businessCount: asInt(meta['business_count'], pins.length),
      listingCount: asInt(meta['listing_count'], pins.fold(0, (s, p) => s + p.activeListingCount)),
    );
  }
}

/// CATALOG (müşteri keşfet) uçları — sözleşme §5.
abstract interface class DiscoverRepository {
  /// GET `/categories`
  Future<List<FoodCategory>> categories();

  /// Sunucudaki iş kuralları (komisyon oranı, iptal penceresi, en uzun teslim aralığı). Kimlik gerektirmez.
  Future<BusinessRules> businessRules();

  /// GET `/listings`
  Future<ListingSearchResult> nearbyListings(NearbyQuery query);

  /// GET `/map/pins` (lat/lng zorunlu: kullanıcı konumu ya da harita merkezi)
  Future<MapPinsResult> mapPins({
    required double lat,
    required double lng,
    double radiusKm = DiscoverFilters.defaultRadiusKm,
    DiscoverFilters filters = const DiscoverFilters(),
  });

  /// GET `/listings/route`
  Future<ListingSearchResult> routeListings(RouteQuery query);

  /// Konum satırı metni ("Avcılar, Cihangir"); bulunamazsa null.
  Future<String?> placeName(double lat, double lng);
}
