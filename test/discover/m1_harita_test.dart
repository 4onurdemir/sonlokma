import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'discover_test_helpers.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  testWidgets('M1 açılış: pinler ve bilgi kapsülü', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discover);
    expect(find.text('Ürün ya da esnaf ara'), findsOneWidget);
    expect(find.text('★ 4,8'), findsOneWidget);
    expect(find.textContaining('Yakınında 4 esnaf'), findsOneWidget);
  });

  testWidgets('M1.a pine dokununca önizleme, oradan profile', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discover);
    await tester.tap(find.text('★ 4,8'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('pin-preview')), findsOneWidget);
    expect(find.text('Lale Pastanesi'), findsOneWidget);
    expect(find.text('Profile git'), findsOneWidget);
    await tester.tap(find.text('Profile git'));
    await tester.pumpAndSettle();
    expect(find.textContaining('isletme 01MOCKBUSINESS'), findsOneWidget);
  });

  testWidgets('M1 Liste anahtarı M2\'ye geçer', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discover);
    await tester.tap(find.text('Liste'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ilan · Uzaklığa göre'), findsOneWidget);
  });
}
