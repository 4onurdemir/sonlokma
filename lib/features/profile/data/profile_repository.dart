import 'address.dart';

export 'address.dart';

/// Profil (M11): adresler; tasarruf/analitik yöntemleri ekranlarıyla eklenecek. Sözleşme §5/§6.
abstract interface class ProfileRepository {
  Future<List<Address>> addresses();
}
