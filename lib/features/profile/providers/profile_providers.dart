import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../data/profile_api_repository.dart';
import '../data/profile_mock_repository.dart';
import '../data/profile_repository.dart';
import '../data/reverse_geocoder.dart';

export '../data/profile_repository.dart';
export '../data/reverse_geocoder.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => AppEnv.useMock ? MockProfileRepository() : ApiProfileRepository(ref.read(apiClientProvider)),
);

final addressesProvider = FutureProvider.autoDispose<List<Address>>(
  (ref) => ref.read(profileRepositoryProvider).addresses(),
);

/// M11 tasarruf sayacı.
final savingsProvider = FutureProvider.autoDispose<Savings>((ref) => ref.read(profileRepositoryProvider).savings());

/// M11.c analitiğim (dönem).
final myAnalyticsProvider = FutureProvider.autoDispose.family<MyAnalytics, AnalyticsPeriod>(
  (ref, period) => ref.read(profileRepositoryProvider).analytics(period),
);

/// M11.b ters coğrafi kodlama (OSM Nominatim). Testte override edilir (ağ yok).
final reverseGeocoderProvider = Provider<ReverseGeocoder>((ref) => NominatimReverseGeocoder());

/// M11.b haritada OSM karoları yüklensin mi (testte `false`).
final mapTilesEnabledProvider = Provider<bool>((ref) => true);
