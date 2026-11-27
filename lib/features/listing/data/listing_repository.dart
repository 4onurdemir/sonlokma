import '../../../core/models/domain.dart';

/// İlan detayı (M4) ve esnaf profili (M5). Sözleşme §5 dolunca yolları doğrula.
abstract interface class ListingRepository {
  Future<Listing> listing(String id);
  Future<Business> business(String id);
}
