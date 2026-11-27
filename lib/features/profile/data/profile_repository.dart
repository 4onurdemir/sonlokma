import 'address.dart';
import 'profile_models.dart';

export 'address.dart';
export 'profile_models.dart';

/// Profil (M11): tasarruf sayacı, analitiğim, adresler. Sözleşme: `/me/savings`, `/me/analytics`, `/addresses`.
abstract interface class ProfileRepository {
  /// GET `/addresses` (sayfasız).
  Future<List<Address>> addresses();

  /// POST `/addresses` → 201. Ev/İş ikincisi `409 address_exists`.
  Future<Address> addAddress(AddressInput input);

  /// PATCH `/addresses/{id}`.
  Future<Address> updateAddress(String id, AddressInput input);

  /// DELETE `/addresses/{id}` → 204.
  Future<void> deleteAddress(String id);

  /// GET `/me/savings`.
  Future<Savings> savings();

  /// GET `/me/analytics?period=`.
  Future<MyAnalytics> analytics(AnalyticsPeriod period);
}
