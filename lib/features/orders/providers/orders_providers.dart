import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../../../core/models/domain.dart';
import '../../auth/providers/auth_providers.dart' show sessionProvider;
import '../data/orders_api_repository.dart';
import '../data/orders_mock_repository.dart';
import '../data/orders_repository.dart';

export '../data/orders_repository.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => AppEnv.useMock ? MockOrdersRepository() : ApiOrdersRepository(ref.read(apiClientProvider)),
);

/// `true` → aktif, `false` → geçmiş (ilk sayfa).
final myOrdersProvider = FutureProvider.autoDispose.family<Paginated<CustomerOrder>, bool>(
  (ref, active) => ref.read(ordersRepositoryProvider).myOrders(active: active),
);

/// M7'de açık sekme (0 Aktif, 1 Geçmiş). Profil'deki "Sipariş geçmişi" Geçmiş'i buradan açar; hesap değişince sıfırlanır.
class OrdersTabNotifier extends Notifier<int> {
  @override
  int build() {
    ref.watch(sessionProvider.select((s) => s?.user.id));
    return 0;
  }

  void set(int tab) => state = tab;
}

final ordersTabProvider = NotifierProvider<OrdersTabNotifier, int>(OrdersTabNotifier.new);

/// Son başarılı sipariş yanıtları: teslimde internet koparsa QR + kod buradan gösterilir.
final _orderCache = <String, CustomerOrder>{};

final orderProvider = FutureProvider.autoDispose.family<CustomerOrder, String>((ref, id) async {
  try {
    final o = await ref.read(ordersRepositoryProvider).order(id);
    _orderCache[id] = o;
    return o;
  } on ApiException catch (e) {
    final cached = _orderCache[id];
    if (e.isNetwork && cached != null) return cached;
    rethrow;
  }
});

/// Bir işlemin döndürdüğü güncel siparişi önbelleğe yaz (detay yeniden yüklenmeden önce).
void cacheOrder(CustomerOrder o) => _orderCache[o.id] = o;

/// Alt menüde "Siparişlerim" rozeti. Hata olursa rozet gösterilmez.
/// Hesaba bağlı: misafirde istek atılmaz (0), hesap değişince yeniden çekilir.
final activeOrderCountProvider = FutureProvider.autoDispose<int>((ref) async {
  if (ref.watch(sessionProvider.select((s) => s?.user.id)) == null) return 0;
  try {
    final page = await ref.read(ordersRepositoryProvider).myOrders(active: true);
    return page.total;
  } catch (_) {
    return 0;
  }
});

/// Sipariş verildi / iptal / check-in / puan sonrası: listeler, detay ve alt menü rozeti tazelenir.
/// Kapsayıcıyı `await` öncesinde al (`ProviderScope.containerOf(context, listen: false)`): ekran kapansa da rozet tazelenir.
void invalidateOrders(ProviderContainer c, {String? orderId}) {
  c.invalidate(myOrdersProvider);
  c.invalidate(activeOrderCountProvider);
  if (orderId != null) c.invalidate(orderProvider(orderId));
}

/// M4 → M6 taşınan seçimler (adet, kap, alerjen onayı).
class CheckoutDraft {
  const CheckoutDraft({
    required this.listingId,
    this.quantity = 1,
    this.bringsContainer = false,
    this.allergenConsent = false,
  });
  final String listingId;
  final int quantity;
  final bool bringsContainer;
  final bool allergenConsent;
}

class CheckoutDraftNotifier extends Notifier<CheckoutDraft?> {
  @override
  CheckoutDraft? build() => null;

  void set(CheckoutDraft draft) => state = draft;
  void clear() => state = null;
}

final checkoutDraftProvider = NotifierProvider<CheckoutDraftNotifier, CheckoutDraft?>(CheckoutDraftNotifier.new);
