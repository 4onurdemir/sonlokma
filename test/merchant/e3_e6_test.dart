import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e3_ana_sayfa_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e9_isletmem_screen.dart';

import 'merchant_test_helpers.dart';

void main() {
  setUp(merchantTestSetUp);

  testWidgets('E3: özet + bekleyen teslim → Teslim et E5 kod girişine gider', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantHome);
    expect(find.text('BUGÜNKÜ KAZANÇ (NET)'), findsOneWidget);
    expect(find.text('Bekleyen teslimler'), findsOneWidget);
    expect(find.text('Bugünkü ilanlar'), findsOneWidget);
    expect(find.textContaining('Elif Y.'), findsOneWidget);

    await tester.tap(find.text('Teslim et').first);
    await tester.pumpAndSettle();
    expect(find.text('Müşterinin uygulamasındaki 4 haneli kodu gir.'), findsOneWidget);
    expect(find.textContaining('#GS-7K2M'), findsOneWidget);
  });

  testWidgets('E3: sağ üstteki avatara dokununca İşletmem sekmesi açılır', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantHome);
    expect(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'İşletmem'), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('e3-avatar'))).shortestSide, greaterThanOrEqualTo(44));

    await tester.tap(find.byKey(const Key('e3-avatar')));
    await tester.pumpAndSettle();
    expect(find.byType(E9IsletmemScreen), findsOneWidget);
    expect(find.byType(E3AnaSayfaScreen), findsNothing);
  });

  testWidgets('E3.a: sekmeler + boş olmayan liste, Geçmiş sekmesine geçiş', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantListings);
    expect(find.text('İlanlarım'), findsOneWidget);
    expect(find.text('Yayında'), findsWidgets);
    await tester.tap(find.text('Geçmiş'));
    await tester.pumpAndSettle();
    expect(find.text('Sürpriz pastane kutusu'), findsOneWidget);
  });

  testWidgets('E6: Bekleyen sekmesi, Tümü aralığı, Teslim edilen sekmesine geçiş', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantOrders);
    expect(find.text('Siparişler'), findsOneWidget);
    expect(find.text('Elif Y.'), findsOneWidget);
    await tester.tap(find.text('Tümü'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teslim edilen'));
    await tester.pumpAndSettle();
    expect(find.text('Burak T.'), findsOneWidget);
    expect(find.text('Puanla'), findsOneWidget);
  });

  testWidgets('E6.a: detay + tutar kırılımı, teslim edilmiş siparişte puanla → E7 → gönder', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantOrder('01MOCKORDER000000000000M04'));
    expect(find.text('Sipariş #GS-2TQB'), findsOneWidget);
    expect(find.text('Serbest bırakıldı'), findsOneWidget);
    await tester.tap(find.text('Müşteriyi puanla'));
    await tester.pumpAndSettle();
    expect(find.text('Müşteri nasıldı?'), findsOneWidget);

    await tester.tap(find.text('Gönder'));
    await tester.pumpAndSettle();
    expect(find.text('Puan vermek için yıldızlara dokun.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('star-4')));
    await tester.pump();
    await tester.tap(find.text('Gönder'));
    await tester.pumpAndSettle();
    expect(find.text('Müşteri nasıldı?'), findsNothing);
    expect(find.text('Verdiğin puan'), findsOneWidget);
  });
}
