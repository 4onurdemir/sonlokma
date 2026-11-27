import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/mock/mock_data.dart';
import 'package:gunsonu/features/orders/presentation/screens/m8_puanla_screen.dart';
import 'package:gunsonu/features/orders/presentation/screens/m9_raporla_screen.dart';

import 'test_harness.dart';

const _delivered = '01MOCKORDER000000000000002';

void main() {
  testWidgets('M8 yıldızsız Gönder hata verir; puanlayınca kaydedilir', (tester) async {
    await pumpScreen(
      tester,
      path: '/siparis/:id/puanla',
      initialLocation: '/siparis/$_delivered/puanla',
      builder: (s) => M8PuanlaScreen(orderId: s.pathParameters['id']!),
    );
    expect(find.text('Yemek nasıldı?'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('m8-send')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('m8-send')));
    await settle(tester);
    expect(find.text('Puan vermek için yıldızlara dokun.'), findsNWidgets(2));

    await tester.ensureVisible(find.byKey(const Key('m8-food')));
    await settle(tester);
    await tester.tap(
      find.descendant(of: find.byKey(const Key('m8-food')), matching: find.byIcon(Icons.star_outline_rounded)).at(4),
    );
    await tester.tap(
      find
          .descendant(of: find.byKey(const Key('m8-business')), matching: find.byIcon(Icons.star_outline_rounded))
          .at(3),
    );
    await settle(tester);
    expect(find.text('Puan vermek için yıldızlara dokun.'), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('m8-send')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('m8-send')));
    await settle(tester);
    expect(find.text('Teşekkürler! Puanın kaydedildi.'), findsOneWidget);
  });

  testWidgets('M9 sebep zorunlu; Diğer seçilince açıklama zorunlu; gönderilir', (tester) async {
    await pumpScreen(
      tester,
      path: '/raporla/:type/:id',
      initialLocation: '/raporla/listing/${MockIds.listing}',
      builder: (s) => M9RaporlaScreen(targetType: s.pathParameters['type']!, targetId: s.pathParameters['id']!),
    );
    expect(find.text('İlanı raporla'), findsOneWidget);
    await tester.tap(find.text('Gönder'));
    await settle(tester);
    expect(find.text('Bir sebep seç.'), findsOneWidget);

    await tester.tap(find.text('Diğer'));
    await tester.tap(find.text('Gönder'));
    await settle(tester);
    expect(find.text('Kısaca ne olduğunu yaz.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Fotoğraftaki ürün gelmedi.');
    await tester.tap(find.text('Gönder'));
    await settle(tester);
    expect(find.text('Raporun alındı. Teşekkürler.'), findsOneWidget);
  });
}
