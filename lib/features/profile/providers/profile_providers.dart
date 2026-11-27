import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../data/profile_api_repository.dart';
import '../data/profile_mock_repository.dart';
import '../data/profile_repository.dart';

export '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => AppEnv.useMock ? MockProfileRepository() : ApiProfileRepository(ref.read(apiClientProvider)),
);

final addressesProvider = FutureProvider.autoDispose<List<Address>>(
  (ref) => ref.read(profileRepositoryProvider).addresses(),
);
