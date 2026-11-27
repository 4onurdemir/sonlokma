import '../../../core/models/domain.dart';
import 'listing_models.dart';

export 'listing_models.dart';

/// İlan detayı (M4) ve esnaf profili (M5), sözleşme §5 CATALOG.
abstract interface class ListingRepository {
  /// `GET /listings/{id}` (`lat`, `lng` → `distance_m`). Her durumdaki ilan döner.
  Future<Listing> listing(String id, {double? lat, double? lng});

  /// `GET /businesses/{id}` (`lat`, `lng` → şubelerde `distance_m`).
  Future<BusinessProfile> businessProfile(String id, {double? lat, double? lng});

  /// `GET /businesses/{id}/past-sales` (sayfalı).
  Future<Paginated<PastSale>> pastSales(String businessId, {int page = 1});

  /// `GET /businesses/{id}/reviews` (sayfalı).
  Future<Paginated<Review>> reviews(String businessId, {int page = 1});
}
