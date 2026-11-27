import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/models/domain.dart';
import 'orders_repository.dart';

/// Sözleşme §6 ORDERS (müşteri uçları) + `POST /reports`.
class ApiOrdersRepository implements OrdersRepository {
  ApiOrdersRepository(this._api);
  final ApiClient _api;

  static CustomerOrder _unwrap(Json body) => CustomerOrder.fromJson(asJsonOrNull(body['data']) ?? body);

  @override
  Future<Paginated<CustomerOrder>> myOrders({required bool active, int page = 1}) =>
      _api.getPage('/orders', CustomerOrder.fromJson, page: page, query: {'tab': active ? 'active' : 'past'});

  @override
  Future<CustomerOrder> order(String id) => _api.getData('/orders/$id', CustomerOrder.fromJson);

  @override
  Future<CustomerOrder> placeOrder(PlaceOrderInput input, {required String idempotencyKey}) async {
    try {
      final res = await _api.dio.post<Object?>(
        '/orders',
        data: input.toJson(),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );
      final data = res.data;
      return _unwrap(data is Map ? data.cast<String, dynamic>() : const {});
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<CustomerOrder> cancel(String id) async => _unwrap(await _api.postJson('/orders/$id/cancel'));

  @override
  Future<CustomerOrder> checkIn(String id, {required double lat, required double lng}) async =>
      _unwrap(await _api.postJson('/orders/$id/check-in', body: {'lat': lat, 'lng': lng}));

  @override
  Future<CustomerOrder> rate(String id, {required int foodScore, required int businessScore, String? comment}) async =>
      _unwrap(
        await _api.postJson(
          '/orders/$id/rating',
          body: {
            'food_score': foodScore,
            'business_score': businessScore,
            'comment': (comment?.trim().isEmpty ?? true) ? null : comment!.trim(),
          },
        ),
      );

  @override
  Future<void> report(ReportInput input) => _api.postJson('/reports', body: input.toJson());
}
