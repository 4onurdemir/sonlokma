import '../../../core/api/api_client.dart';
import '../../../core/models/domain.dart';
import 'listing_repository.dart';

class ApiListingRepository implements ListingRepository {
  ApiListingRepository(this._api);
  final ApiClient _api;

  // TODO(sözleşme §5): yolları doğrula.
  @override
  Future<Listing> listing(String id) => _api.getData('/listings/$id', Listing.fromJson);

  @override
  Future<Business> business(String id) => _api.getData('/businesses/$id', Business.fromJson);
}
