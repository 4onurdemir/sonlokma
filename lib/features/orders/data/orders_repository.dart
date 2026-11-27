import '../../../core/models/domain.dart';
import 'customer_order.dart';

export 'customer_order.dart';

/// Müşteri siparişleri (M6–M9), sözleşme §6 ORDERS. Dönen her sipariş CustomerOrderDetail'dir.
abstract interface class OrdersRepository {
  /// `GET /orders?tab=active|past` — `active: true` → Aktif (paid + disputed), `false` → Geçmiş.
  Future<Paginated<CustomerOrder>> myOrders({required bool active, int page = 1});

  /// `GET /orders/{id}`.
  Future<CustomerOrder> order(String id);

  /// `POST /orders` — sipariş + taklit ödeme tek adımda. Aynı [idempotencyKey] ile tekrar → aynı sipariş.
  /// Hatalar: `card_declined` (402), `out_of_stock` / `insufficient_stock` / `listing_unavailable` (409), 422 alanlar.
  Future<CustomerOrder> placeOrder(PlaceOrderInput input, {required String idempotencyKey});

  /// `POST /orders/{id}/cancel`. Süre geçtiyse `cancel_window_closed`.
  Future<CustomerOrder> cancel(String id);

  /// `POST /orders/{id}/check-in`. Uzaksa `too_far` (+`distance_m`), aralık dışı `outside_pickup_window`.
  Future<CustomerOrder> checkIn(String id, {required double lat, required double lng});

  /// `POST /orders/{id}/rating`.
  Future<CustomerOrder> rate(String id, {required int foodScore, required int businessScore, String? comment});

  /// `POST /reports`. Aynı hedefe açık rapor varsa `already_reported`.
  Future<void> report(ReportInput input);
}
