import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../../../core/models/domain.dart';
import '../data/listing_api_repository.dart';
import '../data/listing_mock_repository.dart';
import '../data/listing_repository.dart';

export '../data/listing_repository.dart';

final listingRepositoryProvider = Provider<ListingRepository>(
  (ref) => AppEnv.useMock ? MockListingRepository() : ApiListingRepository(ref.read(apiClientProvider)),
);

final listingProvider = FutureProvider.autoDispose.family<Listing, String>(
  (ref, id) => ref.read(listingRepositoryProvider).listing(id),
);

final businessProvider = FutureProvider.autoDispose.family<Business, String>(
  (ref, id) => ref.read(listingRepositoryProvider).business(id),
);
