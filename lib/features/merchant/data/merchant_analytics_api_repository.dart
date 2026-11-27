import '../../../core/api/api_client.dart';
import 'merchant_analytics_repository.dart';

class ApiMerchantAnalyticsRepository implements MerchantAnalyticsRepository {
  ApiMerchantAnalyticsRepository(this._api);
  final ApiClient _api;

  @override
  Future<MerchantAnalytics> analytics(MerchantPeriod period) =>
      _api.getData('/merchant/analytics', MerchantAnalytics.fromJson, query: {'period': period.value});
}
