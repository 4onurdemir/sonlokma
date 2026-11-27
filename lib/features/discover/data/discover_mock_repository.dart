import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import 'discover_repository.dart';

class MockDiscoverRepository implements DiscoverRepository {
  static const _latency = Duration(milliseconds: 500);

  @override
  Future<List<FoodCategory>> categories() async {
    await Future<void>.delayed(_latency);
    return MockData.categories;
  }

  @override
  Future<Paginated<Listing>> nearbyListings(NearbyQuery query) async {
    await Future<void>.delayed(_latency);
    final items = MockData.listings.where((l) {
      if (query.type != null && l.type.value != query.type) return false;
      if (query.containerDiscountOnly && !l.hasContainerDiscount) return false;
      if (query.categoryIds.isNotEmpty && !query.categoryIds.contains(l.category?.id)) return false;
      if (query.minPrice != null && l.price < query.minPrice!) return false;
      if (query.maxPrice != null && l.price > query.maxPrice!) return false;
      if (query.lat != null && (l.distanceM ?? 0) > query.radiusM) return false;
      final q = query.search?.trim().toLowerCase();
      if (q != null &&
          q.isNotEmpty &&
          !l.title.toLowerCase().contains(q) &&
          !(l.business?.displayName.toLowerCase().contains(q) ?? false)) {
        return false;
      }
      return true;
    }).toList();
    switch (query.sort) {
      case 'price_asc':
        items.sort((a, b) => a.price.compareTo(b.price));
      case 'price_desc':
        items.sort((a, b) => b.price.compareTo(a.price));
      case 'distance':
        items.sort((a, b) => (a.distanceM ?? 0).compareTo(b.distanceM ?? 0));
      default:
        items.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    }
    return Paginated.slice(items, page: query.page, perPage: query.perPage);
  }
}
