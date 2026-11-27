import '../../../core/api/api_client.dart';
import '../../../core/models/domain.dart';
import 'discover_repository.dart';

class ApiDiscoverRepository implements DiscoverRepository {
  ApiDiscoverRepository(this._api);
  final ApiClient _api;

  // TODO(sözleşme §5): CATALOG bölümü yazılınca yolları ve sorgu adlarını doğrula.
  @override
  Future<List<FoodCategory>> categories() => _api.getList('/categories', FoodCategory.fromJson);

  @override
  Future<Paginated<Listing>> nearbyListings(NearbyQuery query) async {
    final body = await _api.getJson('/listings', query: query.toQuery());
    return Paginated.fromJson(body, Listing.fromJson);
  }
}
