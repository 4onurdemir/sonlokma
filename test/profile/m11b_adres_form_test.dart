import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';
import 'package:gunsonu/core/utils/location_service.dart';
import 'package:gunsonu/features/profile/data/profile_mock_repository.dart';
import 'package:gunsonu/features/profile/presentation/screens/m11b_adres_form_screen.dart';
import 'package:gunsonu/features/profile/providers/profile_providers.dart';

import 'profile_test_harness.dart';

class _FakeGeocoder implements ReverseGeocoder {
  @override
  Future<String?> lookup(double lat, double lng, {CancelToken? cancelToken}) async =>
      'İAÜ Avcılar Kampüsü, Cihangir Mah. Firuzköy Blv.';
}

final _position = Position(
  latitude: 41.0045,
  longitude: 28.7275,
  timestamp: DateTime(2026),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

const _session = AppSession(
  user: AppUser(id: '1', name: 'Elif Yıldız', email: 'elif.yildiz@gmail.com', emailVerified: true),
  profile: AppProfile(role: LabeledValue('customer', 'Müşteri'), status: LabeledValue('active', 'Aktif')),
);

void main() {
  final overrides = [
    sessionProvider.overrideWithValue(_session),
    profileRepositoryProvider.overrideWithValue(MockProfileRepository(delay: Duration.zero)),
    reverseGeocoderProvider.overrideWithValue(_FakeGeocoder()),
    mapTilesEnabledProvider.overrideWithValue(false),
    currentPositionProvider.overrideWith((ref) async => null),
  ];

  testWidgets('M11.b açılır: harita, ters kodlanmış adres, Kaydet', (tester) async {
    await pumpScreen(tester, const M11bAdresFormScreen(), overrides: overrides);
    expect(find.text('Adres seç'), findsOneWidget);
    expect(find.text('İAÜ Avcılar Kampüsü'), findsOneWidget);
    expect(find.text('Kaydet'), findsOneWidget);
  });

  testWidgets('M11.b tür seçilmeden Kaydet → "Adres türünü seç."', (tester) async {
    await pumpScreen(tester, const M11bAdresFormScreen(), overrides: overrides);
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Adres türünü seç.'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'İş'));
    await tester.pumpAndSettle();
    expect(find.text('Adres türünü seç.'), findsNothing);
    expect(find.text('İş adresi'), findsOneWidget);
  });

  testWidgets('M11.b konum yok ve harita oynatılmadıysa varsayılan nokta kaydedilmez', (tester) async {
    await pumpScreen(tester, const M11bAdresFormScreen(initialLabel: 'home'), overrides: overrides);
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Haritayı kaydırarak adresinin yerini seç.'), findsOneWidget);
    expect(find.textContaining('ROUTE'), findsNothing);
  });

  testWidgets('M11.b kayıtlı türü yeniden eklemek address_exists → düzenleme rotası', (tester) async {
    await pumpScreen(
      tester,
      const M11bAdresFormScreen(initialLabel: 'home'),
      overrides: [...overrides.take(3), currentPositionProvider.overrideWith((ref) async => _position)],
    );
    expect(find.text('Ev adresi'), findsOneWidget);
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('ROUTE /adres/01MOCKADDRESS0000000000001/duzenle'), findsOneWidget);
  });

  testWidgets('M11.b düzenleme: mevcut adres yüklenir ve kaydedilir', (tester) async {
    await pumpScreen(tester, const M11bAdresFormScreen(addressId: '01MOCKADDRESS0000000000002'), overrides: overrides);
    expect(find.text('İş adresi'), findsOneWidget);
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('ROUTE /profil/adreslerim'), findsOneWidget);
  });
}
