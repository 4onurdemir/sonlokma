import '../../../core/api/api_client.dart';
import '../../../core/models/domain.dart';
import 'orders_repository.dart';

class ApiOrdersRepository implements OrdersRepository {
  ApiOrdersRepository(this._api);
  final ApiClient _api;

  // TODO(sözleşme §6): yolları ve `scope` parametresini doğrula.
  @override
  Future<Paginated<Order>> myOrders({required bool active, int page = 1}) =>
      _api.getPage('/orders', Order.fromJson, page: page, query: {'scope': active ? 'active' : 'past'});

  @override
  Future<Order> order(String id) => _api.getData('/orders/$id', Order.fromJson);
}
