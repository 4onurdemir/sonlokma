import '../../../core/api/api_client.dart';
import 'profile_repository.dart';

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._api);
  final ApiClient _api;

  // TODO(sözleşme §5): yolu doğrula.
  @override
  Future<List<Address>> addresses() => _api.getList('/addresses', Address.fromJson);
}
