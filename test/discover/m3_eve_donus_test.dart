import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'discover_test_helpers.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  testWidgets('M3 açılış: varsayılan Nereden/Nereye ve koridor ilanları', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.goingHome);
    await tester.pumpAndSettle();
    expect(find.text('Eve dönüş'), findsOneWidget);
    expect(find.text('Şu anki konumum'), findsOneWidget);
    expect(find.text('Ev · Denizköşkler Mah. Gümüş Sk. No: 7'), findsOneWidget);
    expect(find.textContaining('Yolunun üstünde'), findsOneWidget);
    expect(find.text('İş → Ev'), findsOneWidget);
  });

  testWidgets('M3.a Nereye sheet: İş seçilir', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.goingHome);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('route-to')));
    await tester.pumpAndSettle();
    expect(find.text('Nereye?'), findsOneWidget);
    expect(find.text('Haritadan seç'), findsOneWidget);
    await tester.tap(find.text('İş').last);
    await tester.pumpAndSettle();
    expect(find.text('İş · İAÜ Avcılar Kampüsü, Cihangir Mah.'), findsOneWidget);
  });

  testWidgets('M3 nokta yokken yönlendirme kartı', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.goingHome, origin: null, addresses: const []);
    await tester.pumpAndSettle();
    expect(find.text('Nereden ve nereye gideceğini seç.'), findsOneWidget);
    expect(find.text('Ev ve iş adresini kaydedersen tek dokunuşla seçersin.'), findsOneWidget);
  });
}
