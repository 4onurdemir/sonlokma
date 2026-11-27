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

/// Sayfalı liste (sözleşme `meta`): ilk sayfa + [loadMore] ile sonrakiler eklenir; aynı anda tek istek.
abstract class _Pager<T> extends AsyncNotifier<Paginated<T>> {
  bool _loading = false;

  Future<Paginated<T>> fetch(int page);

  @override
  Future<Paginated<T>> build() => fetch(1);

  Future<void> loadMore() async {
    final cur = state.value;
    if (cur == null || !cur.hasMore || _loading) return;
    _loading = true;
    try {
      final next = await fetch(cur.currentPage + 1);
      if (!ref.mounted) return;
      state = AsyncData(
        Paginated(
          items: [...cur.items, ...next.items],
          currentPage: next.currentPage,
          lastPage: next.lastPage,
          perPage: next.perPage,
          total: next.total,
        ),
      );
    } catch (_) {
      // Sonraki sayfa alınamadı: eldeki liste kalır, yeniden denenebilir.
    } finally {
      _loading = false;
    }
  }
}

class PastSalesNotifier extends _Pager<PastSale> {
  PastSalesNotifier(this.businessId);
  final String businessId;

  @override
  Future<Paginated<PastSale>> fetch(int page) => ref.read(listingRepositoryProvider).pastSales(businessId, page: page);
}

class ReviewsNotifier extends _Pager<Review> {
  ReviewsNotifier(this.businessId);
  final String businessId;

  @override
  Future<Paginated<Review>> fetch(int page) => ref.read(listingRepositoryProvider).reviews(businessId, page: page);
}

final pastSalesProvider = AsyncNotifierProvider.autoDispose.family<PastSalesNotifier, Paginated<PastSale>, String>(
  PastSalesNotifier.new,
);

final reviewsProvider = AsyncNotifierProvider.autoDispose.family<ReviewsNotifier, Paginated<Review>, String>(
  ReviewsNotifier.new,
);
