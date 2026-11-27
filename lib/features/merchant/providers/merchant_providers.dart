import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../../../core/models/domain.dart';
import '../data/merchant_api_repository.dart';
import '../data/merchant_mock_repository.dart';
import '../data/merchant_repository.dart';

export '../data/merchant_repository.dart';

final merchantRepositoryProvider = Provider<MerchantRepository>(
  (ref) => AppEnv.useMock ? MockMerchantRepository() : ApiMerchantRepository(ref.read(apiClientProvider)),
);

final myListingsProvider = FutureProvider.autoDispose<List<Listing>>(
  (ref) => ref.read(merchantRepositoryProvider).myListings(),
);

/// Bekleyen sipariş sayısı (alt menü "Siparişler" rozeti).
final pendingMerchantOrderCountProvider = FutureProvider<int>((ref) async {
  try {
    final page = await ref.read(merchantRepositoryProvider).orders(status: 'paid');
    return page.total;
  } catch (_) {
    return 0;
  }
});
