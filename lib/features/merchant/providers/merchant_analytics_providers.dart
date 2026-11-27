import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../data/merchant_analytics_api_repository.dart';
import '../data/merchant_analytics_mock_repository.dart';
import '../data/merchant_analytics_repository.dart';

export '../data/merchant_analytics_repository.dart';

final merchantAnalyticsRepositoryProvider = Provider<MerchantAnalyticsRepository>(
  (ref) =>
      AppEnv.useMock ? MockMerchantAnalyticsRepository() : ApiMerchantAnalyticsRepository(ref.read(apiClientProvider)),
);

/// E8 esnaf analitiği (dönem).
final merchantAnalyticsProvider = FutureProvider.autoDispose.family<MerchantAnalytics, MerchantPeriod>(
  (ref, period) => ref.read(merchantAnalyticsRepositoryProvider).analytics(period),
);
