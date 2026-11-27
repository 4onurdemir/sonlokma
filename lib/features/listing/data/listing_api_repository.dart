import '../../../core/api/api_client.dart';
import '../../../core/models/domain.dart';
import 'listing_repository.dart';

class ApiListingRepository implements ListingRepository {
  ApiListingRepository(this._api);
  final ApiClient _api;

  @override
  Future<Listing> listing(String id, {double? lat, double? lng}) =>
      _api.getData('/listings/$id', Listing.fromJson, query: {'lat': lat, 'lng': lng});

  @override
  Future<BusinessProfile> businessProfile(String id, {double? lat, double? lng}) =>
      _api.getData('/businesses/$id', BusinessProfile.fromJson, query: {'lat': lat, 'lng': lng});

  @override
  Future<Paginated<PastSale>> pastSales(String businessId, {int page = 1}) =>
      _api.getPage('/businesses/$businessId/past-sales', PastSale.fromJson, page: page);

  @override
  Future<Paginated<Review>> reviews(String businessId, {int page = 1}) =>
      _api.getPage('/businesses/$businessId/reviews', Review.fromJson, page: page);
}
