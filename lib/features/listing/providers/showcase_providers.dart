import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../data/showcase_api_repository.dart';
import '../data/showcase_mock_repository.dart';
import '../data/showcase_repository.dart';

export '../data/showcase_repository.dart';

final showcaseRepositoryProvider = Provider<ShowcaseRepository>(
  (ref) => AppEnv.useMock ? MockShowcaseRepository() : ApiShowcaseRepository(ref.read(apiClientProvider)),
);

/// M10 vitrin (dönem).
final showcaseProvider = FutureProvider.autoDispose.family<Showcase, ShowcasePeriod>(
  (ref, period) => ref.read(showcaseRepositoryProvider).showcase(period),
);
