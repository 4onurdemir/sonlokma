import '../../../core/api/api_client.dart';
import '../../../core/models/domain.dart';
import 'merchant_repository.dart';

class ApiMerchantRepository implements MerchantRepository {
  ApiMerchantRepository(this._api);
  final ApiClient _api;

  // TODO(sözleşme §5/§6): yolları doğrula.
  @override
  Future<List<Listing>> myListings() => _api.getList('/merchant/listings', Listing.fromJson);

  @override
  Future<Paginated<Order>> orders({String? status, int page = 1}) =>
      _api.getPage('/merchant/orders', Order.fromJson, page: page, query: {'status': status});

  @override
  Future<Order> order(String id) => _api.getData('/merchant/orders/$id', Order.fromJson);
}
