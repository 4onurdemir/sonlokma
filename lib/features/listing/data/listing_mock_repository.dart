import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import 'listing_repository.dart';

class MockListingRepository implements ListingRepository {
  static const _latency = Duration(milliseconds: 400);

  @override
  Future<Listing> listing(String id) async {
    await Future<void>.delayed(_latency);
    return MockData.listingById(id);
  }

  @override
  Future<Business> business(String id) async {
    await Future<void>.delayed(_latency);
    return MockData.businessById(id);
  }
}
