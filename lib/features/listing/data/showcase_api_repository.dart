import '../../../core/api/api_client.dart';
import 'showcase_repository.dart';

class ApiShowcaseRepository implements ShowcaseRepository {
  ApiShowcaseRepository(this._api);
  final ApiClient _api;

  @override
  Future<Showcase> showcase(ShowcasePeriod period) async =>
      Showcase.fromJson(await _api.getJson('/showcase', query: {'period': period.value}));
}
