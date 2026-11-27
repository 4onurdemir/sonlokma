import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../../../core/models/domain.dart';
import '../data/orders_api_repository.dart';
import '../data/orders_mock_repository.dart';
import '../data/orders_repository.dart';

export '../data/orders_repository.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => AppEnv.useMock ? MockOrdersRepository() : ApiOrdersRepository(ref.read(apiClientProvider)),
);

/// `true` → aktif, `false` → geçmiş (ilk sayfa).
final myOrdersProvider = FutureProvider.autoDispose.family<Paginated<Order>, bool>(
  (ref, active) => ref.read(ordersRepositoryProvider).myOrders(active: active),
);

final orderProvider = FutureProvider.autoDispose.family<Order, String>(
  (ref, id) => ref.read(ordersRepositoryProvider).order(id),
);

/// Alt menüde "Siparişlerim" rozeti. Hata olursa rozet gösterilmez.
final activeOrderCountProvider = FutureProvider<int>((ref) async {
  try {
    final page = await ref.read(ordersRepositoryProvider).myOrders(active: true);
    return page.total;
  } catch (_) {
    return 0;
  }
});
