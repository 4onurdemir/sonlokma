import '../../../core/mock/mock_data.dart';
import '../../../core/models/domain.dart';
import 'merchant_repository.dart';

/// Lale Pastanesi (esnaf@gunsonu.test) gözünden veri.
class MockMerchantRepository implements MerchantRepository {
  static const _latency = Duration(milliseconds: 450);

  @override
  Future<List<Listing>> myListings() async {
    await Future<void>.delayed(_latency);
    return MockData.listings.where((l) => l.business?.id == MockIds.business).toList();
  }

  @override
  Future<Paginated<Order>> orders({String? status, int page = 1}) async {
    await Future<void>.delayed(_latency);
    final all = MockData.merchantOrders.where((o) => status == null || o.status.value == status).toList();
    return Paginated.slice(all, page: page);
  }

  @override
  Future<Order> order(String id) async {
    await Future<void>.delayed(_latency);
    return MockData.merchantOrders.firstWhere((o) => o.id == id, orElse: () => MockData.merchantOrders.first);
  }
}
