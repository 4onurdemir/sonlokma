import '../../../core/api/api_client.dart';
import '../../../core/models/domain.dart';
import 'profile_repository.dart';

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._api);
  final ApiClient _api;

  @override
  Future<List<Address>> addresses() => _api.getList('/addresses', Address.fromJson);

  @override
  Future<Address> addAddress(AddressInput input) async {
    final body = await _api.postJson('/addresses', body: input.toJson());
    return Address.fromJson(_unwrap(body));
  }

  @override
  Future<Address> updateAddress(String id, AddressInput input) async {
    final body = await _api.patchJson('/addresses/$id', body: input.toJson());
    return Address.fromJson(_unwrap(body));
  }

  @override
  Future<void> deleteAddress(String id) => _api.deleteJson('/addresses/$id');

  @override
  Future<Savings> savings() => _api.getData('/me/savings', Savings.fromJson);

  @override
  Future<MyAnalytics> analytics(AnalyticsPeriod period) =>
      _api.getData('/me/analytics', MyAnalytics.fromJson, query: {'period': period.value});

  static Json _unwrap(Json body) => asJsonOrNull(body['data']) ?? body;
}
