import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../../../core/models/domain.dart';
import '../../../core/utils/location_service.dart';
import '../data/listing_api_repository.dart';
import '../data/listing_mock_repository.dart';
import '../data/listing_repository.dart';

export '../data/listing_repository.dart';

final listingRepositoryProvider = Provider<ListingRepository>(
  (ref) => AppEnv.useMock ? MockListingRepository() : ApiListingRepository(ref.read(apiClientProvider)),
);

/// Uzaklık için konum (izin yoksa / hata olursa null; ekranı bekletmez).
Future<Position?> _position(Ref ref) async {
  try {
    return await ref.read(currentPositionProvider.future).timeout(const Duration(seconds: 3));
  } catch (_) {
    return null;
  }
}

final listingProvider = FutureProvider.autoDispose.family<Listing, String>((ref, id) async {
  final p = await _position(ref);
  return ref.read(listingRepositoryProvider).listing(id, lat: p?.latitude, lng: p?.longitude);
});

final businessProfileProvider = FutureProvider.autoDispose.family<BusinessProfile, String>((ref, id) async {
  final p = await _position(ref);
  return ref.read(listingRepositoryProvider).businessProfile(id, lat: p?.latitude, lng: p?.longitude);
});

final pastSalesProvider = FutureProvider.autoDispose.family<Paginated<PastSale>, String>(
  (ref, businessId) => ref.read(listingRepositoryProvider).pastSales(businessId),
);

final reviewsProvider = FutureProvider.autoDispose.family<Paginated<Review>, String>(
  (ref, businessId) => ref.read(listingRepositoryProvider).reviews(businessId),
);
