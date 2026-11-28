import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/mock/mock_data.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/features/listing/presentation/screens/m4_ilan_detay_screen.dart';

import 'package:gunsonu/features/listing/providers/listing_providers.dart';

import '../orders/test_harness.dart';

Future<void> _open(WidgetTester tester, String id) => pumpScreen(
  tester,
  path: '/ilan/:id',
  initialLocation: '/ilan/$id',
  builder: (s) => M4IlanDetayScreen(listingId: s.pathParameters['id']!),
);

void main() {
  testWidgets('M4 hata ve yükleme durumunda da geri butonu var', (tester) async {
    for (final state in <AsyncValue<Listing>>[const AsyncError('x', StackTrace.empty), const AsyncLoading()]) {
      await pumpScreen(
        tester,
        path: '/ilan/:id',
        initialLocation: '/ilan/${MockIds.listing}',
        builder: (s) => M4IlanDetayScreen(listingId: s.pathParameters['id']!),
        overrides: [listingProvider(MockIds.listing).overrideWithValue(state)],
      );
      expect(find.byTooltip('Geri'), findsOneWidget);
      await tester.tap(find.byTooltip('Geri'));
      await settle(tester);
      expect(find.text('nav:/kesfet'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('M4 açılır: başlık, fiyat, alerjen, Satın al', (tester) async {
    await _open(tester, MockIds.listing);
    expect(find.text('Çikolatalı yaş pasta (8 kişilik)'), findsOneWidget);
    expect(find.text('Alerjenler'), findsOneWidget);
    expect(find.text('Gluten'), findsOneWidget);
    expect(find.text('Satın al'), findsOneWidget);
    expect(find.text('500 TL tasarruf'), findsOneWidget);
  });

  testWidgets('M4 onaysız Satın al pasif; onaydan sonra M6ya gider', (tester) async {
    await _open(tester, MockIds.listing);
    await tester.ensureVisible(find.byKey(const Key('m4-consent')));
    await settle(tester);
    await tester.tap(find.text('Satın al'));
    await settle(tester);
    expect(find.text('Devam etmek için onay kutusunu işaretle.'), findsOneWidget);
    expect(find.textContaining('nav:'), findsNothing);

    await tester.tap(find.byKey(const Key('m4-consent')));
    await settle(tester);
    expect(find.text('Devam etmek için onay kutusunu işaretle.'), findsNothing);
    await tester.tap(find.text('Satın al'));
    await settle(tester);
    expect(find.text('nav:/odeme/${MockIds.listing}'), findsOneWidget);
  });

  testWidgets('M4 kap anahtarı toplamı günceller', (tester) async {
    await _open(tester, MockIds.listing);
    expect(find.text('500 TL'), findsWidgets);
    await tester.ensureVisible(find.byKey(const Key('m4-container')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('m4-container')));
    await settle(tester);
    expect(find.text('495 TL'), findsOneWidget);
  });

  testWidgets('M4 tükendi: bant, not, Esnafa git', (tester) async {
    await _open(tester, '01MOCKLISTING0000000000099');
    expect(find.text('TÜKENDİ'), findsOneWidget);
    expect(find.textContaining('Bu ilan tükendi.'), findsOneWidget);
    expect(find.text('Esnafa git'), findsOneWidget);
    expect(find.text('Satın al'), findsOneWidget);
  });
}
