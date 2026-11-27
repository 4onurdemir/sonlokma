import '../../../core/models/domain.dart';

/// Keşfet (M1/M2/M3) sorgusu. Varsayılanlar şartname M2.a'ya göre.
class NearbyQuery {
  const NearbyQuery({
    this.lat,
    this.lng,
    this.radiusM = 3000,
    this.categoryIds = const [],
    this.type,
    this.containerDiscountOnly = false,
    this.minPrice,
    this.maxPrice,
    this.sort = 'distance',
    this.search,
    this.page = 1,
    this.perPage = 20,
  });

  final double? lat; // null → konumsuz mod
  final double? lng;
  final int radiusM;
  final List<String> categoryIds;
  final String? type; // product | surprise | null (hepsi)
  final bool containerDiscountOnly;
  final double? minPrice;
  final double? maxPrice;
  final String sort; // distance | price_asc | price_desc | newest
  final String? search;
  final int page;
  final int perPage;

  Map<String, dynamic> toQuery() => {
    'lat': lat,
    'lng': lng,
    'radius_m': radiusM,
    if (categoryIds.isNotEmpty) 'categories': categoryIds.join(','),
    'type': type,
    if (containerDiscountOnly) 'container_discount': 1,
    'min_price': minPrice,
    'max_price': maxPrice,
    'sort': sort,
    'q': search,
    'page': page,
    'per_page': perPage,
  };
}

/// CATALOG (müşteri keşfet) uçları. Sözleşme §5 dolunca yolları doğrula.
abstract interface class DiscoverRepository {
  Future<List<FoodCategory>> categories();
  Future<Paginated<Listing>> nearbyListings(NearbyQuery query);
}
