import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import 'orders_repository.dart';

class MockOrdersRepository implements OrdersRepository {
  static const _latency = Duration(milliseconds: 450);

  @override
  Future<Paginated<Order>> myOrders({required bool active, int page = 1}) async {
    await Future<void>.delayed(_latency);
    final all = MockData.customerOrders.where((o) => o.isActive == active).toList();
    return Paginated.slice(all, page: page);
  }

  @override
  Future<Order> order(String id) async {
    await Future<void>.delayed(_latency);
    return MockData.customerOrders.firstWhere((o) => o.id == id, orElse: () => MockData.customerOrders.first);
  }
}
