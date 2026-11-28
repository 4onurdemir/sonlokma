import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/features/discover/presentation/screens/m1_harita_screen.dart';
import 'package:gunsonu/features/discover/providers/discover_providers.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';

import 'discover_test_helpers.dart';

const _title = Key('discover-location-title');

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  testWidgets('konum başlığına dokununca "Konum seç" açılır; Ev seçilince Keşfet merkezi değişir', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discover, deviceOriginOnly: true);
    final container = ProviderScope.containerOf(tester.element(find.byType(M1HaritaScreen)));
    expect(container.read(discoverOriginProvider).value, testOrigin);

    await tester.tap(find.byKey(_title));
    await tester.pumpAndSettle();
    expect(find.text('Konum seç'), findsOneWidget);
    expect(find.text('Şu anki konumum'), findsOneWidget);
    expect(find.text('Haritadan seç'), findsOneWidget);

    await tester.tap(find.text('Ev'));
    await tester.pumpAndSettle();
    expect(find.text('Konum seç'), findsNothing);
    expect(container.read(discoverCenterProvider)?.kind, RoutePointKind.home);
    expect(container.read(discoverOriginProvider).value, const LatLng(41.0102, 28.7199));
    expect(find.textContaining('Konumun: Ev', findRichText: true), findsOneWidget);

    // "Şu anki konumum" → cihaz konumuna döner.
    await tester.tap(find.byKey(_title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Şu anki konumum'));
    await tester.pumpAndSettle();
    expect(container.read(discoverCenterProvider), isNull);
    expect(container.read(discoverOriginProvider).value, testOrigin);
  });

  testWidgets('konum kapalıyken başlık: "Konumu aç" O5\'e götürür, kayıtlı adres merkez olur', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discover, origin: null, deviceOriginOnly: true);
    final container = ProviderScope.containerOf(tester.element(find.byType(M1HaritaScreen)));
    expect(find.text('Konum kapalı. Uzaklıklar gösterilmiyor.'), findsOneWidget);

    await tester.tap(find.byKey(_title));
    await tester.pumpAndSettle();
    expect(find.text('Konumu aç'), findsOneWidget);
    await tester.tap(find.text('İş'));
    await tester.pumpAndSettle();
    expect(container.read(discoverOriginProvider).value, const LatLng(40.9990, 28.7330));
    expect(find.text('Konum kapalı. Uzaklıklar gösterilmiyor.'), findsNothing);

    container.read(discoverCenterProvider.notifier).set(null);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konumu aç'));
    await tester.pumpAndSettle();
    expect(find.text('O5'), findsOneWidget);
  });
}
