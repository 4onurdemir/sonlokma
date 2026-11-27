import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/features/discover/presentation/widgets/listing_card.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'discover_test_helpers.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  testWidgets('M2 açılış: üst çubuk, sonuç satırı, ilan kartları', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discoverList);
    expect(find.text('Ürün ya da esnaf ara'), findsOneWidget);
    expect(find.text('Harita'), findsOneWidget);
    expect(find.text('Liste'), findsOneWidget);
    expect(find.textContaining('ilan · Uzaklığa göre'), findsOneWidget);
    expect(find.byType(ListingCard), findsWidgets);
    expect(find.text('Çikolatalı yaş pasta (8 kişilik)'), findsOneWidget);
  });

  testWidgets('M2.a filtre sheet açılır, sürpriz paket uygulanır', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discoverList);
    await tester.tap(find.byKey(const Key('chip-filter')));
    await tester.pumpAndSettle();
    expect(find.text('Filtrele'), findsWidgets);
    expect(find.text('Kabını getir indirimi'), findsOneWidget);
    await tester.tap(find.text('Sürpriz paket').last);
    await tester.pumpAndSettle();
    // Sayım 400 ms debounce + sağlayıcı bildirimi.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Uygula (1 ilan)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('Akşam fırın paketi'), findsOneWidget);
    expect(find.text('Çikolatalı yaş pasta (8 kişilik)'), findsNothing);
    expect(find.text('1 filtre açık · Temizle'), findsOneWidget);
  });

  testWidgets('M2.b sıralama: fiyat artan', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discoverList);
    await tester.tap(find.byKey(const Key('chip-sort')));
    await tester.pumpAndSettle();
    expect(find.text('Uzaklık (en yakın)'), findsOneWidget);
    await tester.tap(find.text('Fiyat (artan)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Fiyata göre (artan)'), findsOneWidget);
  });

  testWidgets('M2 karta dokununca ilan detayına gider', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discoverList);
    await tester.tap(find.text('Çikolatalı yaş pasta (8 kişilik)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ilan 01MOCKLISTING'), findsOneWidget);
  });

  testWidgets('M2 konumsuz mod: şerit + En yeni', (tester) async {
    await pumpDiscover(tester, initial: AppRoutes.discoverList, origin: null);
    expect(find.text('Konum kapalı. Uzaklıklar gösterilmiyor.'), findsOneWidget);
    expect(find.textContaining('ilan · En yeni'), findsOneWidget);
  });
}
