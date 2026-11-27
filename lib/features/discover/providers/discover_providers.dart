import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../../../core/models/domain.dart';
import '../data/discover_api_repository.dart';
import '../data/discover_mock_repository.dart';
import '../data/discover_repository.dart';

export '../data/discover_repository.dart';

final discoverRepositoryProvider = Provider<DiscoverRepository>(
  (ref) => AppEnv.useMock ? MockDiscoverRepository() : ApiDiscoverRepository(ref.read(apiClientProvider)),
);

final categoriesProvider = FutureProvider<List<FoodCategory>>(
  (ref) => ref.read(discoverRepositoryProvider).categories(),
);
