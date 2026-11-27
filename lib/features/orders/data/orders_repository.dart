import '../../../core/models/domain.dart';

/// Müşteri siparişleri (M6–M9). Dönen siparişler CustomerOrder: `qrToken` + `pinCode` dolu.
/// Sözleşme §6 dolunca yolları doğrula; ödeme/iptal/check-in/puanlama yöntemleri ORDERS ekranlarıyla eklenecek.
abstract interface class OrdersRepository {
  /// `active: true` → Aktif sekmesi (paid), `false` → Geçmiş.
  Future<Paginated<Order>> myOrders({required bool active, int page = 1});
  Future<Order> order(String id);
}
