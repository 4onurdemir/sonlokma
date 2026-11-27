import 'dart:math' as math;

import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import 'discover_repository.dart';

/// Bellekte keşfet: `MockData.listings` üstünde süzme, sıralama, sayfalama; uzaklıklar şube koordinatından hesaplanır.
class MockDiscoverRepository implements DiscoverRepository {
  MockDiscoverRepository({this.latency = const Duration(milliseconds: 400)});
  final Duration latency;

  @override
  Future<List<FoodCategory>> categories() async {
    await Future<void>.delayed(latency);
    return MockData.categories;
  }

  @override
  Future<BusinessRules> businessRules() async {
    await Future<void>.delayed(latency);
    return const BusinessRules(commissionRate: 12, cancelWindowMinutes: 60, maxPickupHours: 3);
  }

  @override
  Future<ListingSearchResult> nearbyListings(NearbyQuery query) async {
    await Future<void>.delayed(latency);
    final f = query.filters;
    var items = MockData.listings.map((l) => _withDistance(l, query.lat, query.lng)).toList();
    if (query.hasLocation) {
      items = items.where((l) => (l.distanceM ?? 0) <= f.radiusKm * 1000).toList();
    }
    final range = _priceRange(_filter(items, f, withPrice: false));
    items = _filter(items, f);
    _sort(items, query.effectiveSort);
    return ListingSearchResult(
      page: Paginated.slice(items, page: query.page, perPage: query.perPage),
      priceMin: range?.$1,
      priceMax: range?.$2,
    );
  }

  @override
  Future<MapPinsResult> mapPins({
    required double lat,
    required double lng,
    double radiusKm = DiscoverFilters.defaultRadiusKm,
    DiscoverFilters filters = const DiscoverFilters(),
  }) async {
    await Future<void>.delayed(latency);
    final items = _filter(
      MockData.listings.map((l) => _withDistance(l, lat, lng)).where((l) => (l.distanceM ?? 0) <= radiusKm * 1000),
      filters,
    );
    final byBranch = <String, List<Listing>>{};
    for (final l in items) {
      if (l.branch == null) continue;
      byBranch.putIfAbsent(l.branch!.id, () => []).add(l);
    }
    final pins = byBranch.values.map((ls) {
      ls.sort((a, b) => a.pickupStart.compareTo(b.pickupStart));
      final b = ls.first.branch!;
      return MapPin(
        branch: b,
        business: MockData.businessById(ls.first.business!.id),
        activeListingCount: ls.length,
        distanceM: ls.first.distanceM,
        previewListings: ls.take(2).toList(),
      );
    }).toList()..sort((a, b) => (a.distanceM ?? 0).compareTo(b.distanceM ?? 0));
    return MapPinsResult(pins: pins, businessCount: pins.length, listingCount: items.length);
  }

  @override
  Future<ListingSearchResult> routeListings(RouteQuery query) async {
    await Future<void>.delayed(latency);
    final from = (query.fromLat, query.fromLng);
    final to = (query.toLat, query.toLng);
    final rows = <(Listing, double)>[];
    for (final l in MockData.listings) {
      final b = l.branch;
      if (b == null) continue;
      final (d, t) = _toSegment((b.lat, b.lng), from, to);
      if (d <= query.corridorM) rows.add((_copyDistance(l, d.round()), t));
    }
    final range = _priceRange(_filter(rows.map((r) => r.$1), query.filters, withPrice: false));
    final allowed = _filter(rows.map((r) => r.$1), query.filters).map((l) => l.id).toSet();
    final kept = rows.where((r) => allowed.contains(r.$1.id)).toList();
    final sort = query.filters.sort;
    kept.sort((a, b) => a.$2.compareTo(b.$2)); // route: yolda önce gelen önce
    final items = kept.map((r) => r.$1).toList();
    if (sort != 'route') _sort(items, sort);
    return ListingSearchResult(
      page: Paginated.slice(items, page: query.page, perPage: query.perPage),
      priceMin: range?.$1,
      priceMax: range?.$2,
    );
  }

  @override
  Future<String?> placeName(double lat, double lng) async => 'Avcılar, Cihangir';

  // ---- yardımcılar ----

  static List<Listing> _filter(Iterable<Listing> src, DiscoverFilters f, {bool withPrice = true}) {
    final q = f.search?.trim().toLowerCase();
    return src.where((l) {
      if (l.stock <= 0) return false;
      if (f.type != null && l.type.value != f.type) return false;
      if (f.containerDiscountOnly && !l.hasContainerDiscount) return false;
      if (f.categoryIds.isNotEmpty && !f.categoryIds.contains(l.category?.id)) return false;
      if (withPrice && f.minPrice != null && l.price < f.minPrice!) return false;
      if (withPrice && f.maxPrice != null && l.price > f.maxPrice!) return false;
      if (q != null &&
          q.isNotEmpty &&
          !l.title.toLowerCase().contains(q) &&
          !(l.business?.displayName.toLowerCase().contains(q) ?? false)) {
        return false;
      }
      return true;
    }).toList();
  }

  static (double, double)? _priceRange(List<Listing> items) {
    if (items.isEmpty) return null;
    final prices = items.map((l) => l.price);
    return (prices.reduce(math.min), prices.reduce(math.max));
  }

  static void _sort(List<Listing> items, String sort) {
    switch (sort) {
      case 'price_asc':
        items.sort((a, b) => a.price.compareTo(b.price));
      case 'price_desc':
        items.sort((a, b) => b.price.compareTo(a.price));
      case 'distance':
        items.sort((a, b) => (a.distanceM ?? 0).compareTo(b.distanceM ?? 0));
      case 'discount':
        items.sort((a, b) => (b.discountPercent ?? 0).compareTo(a.discountPercent ?? 0));
      case 'pickup':
        items.sort((a, b) => a.pickupStart.compareTo(b.pickupStart));
      default:
        items.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    }
  }

  static Listing _withDistance(Listing l, double? lat, double? lng) {
    if (lat == null || lng == null || l.branch == null) return _copyDistance(l, null);
    return _copyDistance(l, metersBetween(lat, lng, l.branch!.lat, l.branch!.lng).round());
  }

  /// Yaklaşık metre (eşdikdörtgen izdüşüm; kısa mesafede yeterli).
  static double metersBetween(double lat1, double lng1, double lat2, double lng2) {
    final (x, y) = _xy(lat2, lng2, lat1);
    final (x0, y0) = _xy(lat1, lng1, lat1);
    return math.sqrt(math.pow(x - x0, 2) + math.pow(y - y0, 2));
  }

  static (double, double) _xy(double lat, double lng, double refLat) {
    const r = 6371000.0;
    return (lng * math.pi / 180 * r * math.cos(refLat * math.pi / 180), lat * math.pi / 180 * r);
  }

  /// Noktanın doğru parçasına uzaklığı (m) ve parça üstündeki konumu (0–1).
  static (double, double) _toSegment((double, double) p, (double, double) a, (double, double) b) {
    final ref = a.$1;
    final (px, py) = _xy(p.$1, p.$2, ref);
    final (ax, ay) = _xy(a.$1, a.$2, ref);
    final (bx, by) = _xy(b.$1, b.$2, ref);
    final dx = bx - ax, dy = by - ay;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0 ? 0.0 : (((px - ax) * dx + (py - ay) * dy) / len2).clamp(0.0, 1.0);
    final cx = ax + t * dx, cy = ay + t * dy;
    return (math.sqrt(math.pow(px - cx, 2) + math.pow(py - cy, 2)), t);
  }

  static Listing _copyDistance(Listing l, int? d) => Listing(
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
    expiresOn: l.expiresOn,
    containerDiscount: l.containerDiscount,
    containsPackaged: l.containsPackaged,
    sttConfirmed: l.sttConfirmed,
    status: l.status,
    isPurchasable: l.isPurchasable,
    distanceM: d,
    category: l.category,
    branch: l.branch,
    business: l.business,
    createdAt: l.createdAt,
  );
}
