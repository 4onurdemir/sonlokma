import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  final overrides = [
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

  testWidgets('M11.b kayıtlı türü yeniden eklemek address_exists → düzenleme rotası', (tester) async {
    await pumpScreen(tester, const M11bAdresFormScreen(initialLabel: 'home'), overrides: overrides);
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
