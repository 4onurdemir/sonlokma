import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/env.dart';
import '../../auth/providers/auth_providers.dart' show sessionProvider;
import '../data/profile_api_repository.dart';
import '../data/profile_mock_repository.dart';
import '../data/profile_repository.dart';
import '../data/reverse_geocoder.dart';

export '../data/profile_repository.dart';
export '../data/reverse_geocoder.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => AppEnv.useMock ? MockProfileRepository() : ApiProfileRepository(ref.read(apiClientProvider)),
);

/// Kayıtlı adresler. Keşfet (M3, konum başlığı) misafire de açık: oturum yokken istek atılmaz, liste boştur
/// ("Ev/İş adresi ekle" satırları girişe götürür); giriş yapılınca yeniden çekilir.
final addressesProvider = FutureProvider.autoDispose<List<Address>>((ref) async {
  if (ref.watch(sessionProvider.select((s) => s?.user.id)) == null) return const [];
  return ref.read(profileRepositoryProvider).addresses();
});

/// M11 tasarruf sayacı.
final savingsProvider = FutureProvider.autoDispose<Savings>((ref) => ref.read(profileRepositoryProvider).savings());

/// M11.c analitiğim (dönem).
final myAnalyticsProvider = FutureProvider.autoDispose.family<MyAnalytics, AnalyticsPeriod>(
  (ref, period) => ref.read(profileRepositoryProvider).analytics(period),
);

/// M11.b ters coğrafi kodlama (OSM Nominatim). Testte override edilir (ağ yok).
final reverseGeocoderProvider = Provider<ReverseGeocoder>((ref) => NominatimReverseGeocoder());

/// M11.b haritada OSM karoları yüklensin mi (testte `false`).
final mapTilesEnabledProvider = Provider<bool>((ref) => true);

/// Profil fotoğrafı seçici (kamera / galeri). Yükleme öncesi küçültür. Testte sahte alt sınıfla değiştir.
class AvatarPicker {
  const AvatarPicker();

  /// Seçilen dosyanın yolu; vazgeçilirse `null`. İzin reddinde [PlatformException] fırlayabilir.
  Future<String?> pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 80);
    return file?.path;
  }
}

final avatarPickerProvider = Provider<AvatarPicker>((ref) => const AvatarPicker());
