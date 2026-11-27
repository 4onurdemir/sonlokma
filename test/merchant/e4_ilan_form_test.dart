import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e4_ilan_form_screen.dart';

import 'merchant_test_helpers.dart';

void main() {
  setUp(merchantTestSetUp);

  testWidgets('E4: boş formda Yayınla → fotoğraf ve ad hataları', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantListingNew);
    expect(find.text('Yeni ilan'), findsOneWidget);
    expect(find.text('Temel bilgiler'), findsOneWidget);
    await tester.tap(find.text('Yayınla'));
    await tester.pumpAndSettle();
    expect(find.text('En az bir fotoğraf ekle.'), findsOneWidget);
    expect(find.text('Ürün adını yaz.'), findsOneWidget);
  });

  testWidgets('E4: 3 saati aşan teslim aralığı hatası', (tester) async {
    final t = DateTime.now().add(const Duration(days: 1));
    final start = DateTime(t.year, t.month, t.day, 18, 30);
    final end = DateTime(t.year, t.month, t.day, 22);
    await pumpMerchantScreen(tester, E4IlanFormScreen(initialStart: start, initialEnd: end));

    await tester.tap(find.byKey(const ValueKey('add-photo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galeriden seç'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Çikolatalı yaş pasta');
    await tester.enterText(find.byType(TextField).at(1), '500');
    await tester.pump();
    expect(find.textContaining('440 TL'), findsOneWidget);

    await tester.tap(find.text('Yayınla'));
    await tester.pumpAndSettle();
    expect(find.text('Teslim aralığı en fazla 3 saat olabilir.'), findsOneWidget);
  });

  testWidgets('E4: geçerli ilan → Önizle → E4.a → Yayınla', (tester) async {
    final t = DateTime.now().add(const Duration(days: 1));
    await pumpMerchantScreen(
      tester,
      E4IlanFormScreen(
        initialStart: DateTime(t.year, t.month, t.day, 20),
        initialEnd: DateTime(t.year, t.month, t.day, 21),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('add-photo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kamerayla çek'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Frambuazlı cheesecake');
    await tester.enterText(find.byType(TextField).at(1), '55');
    await tester.pump();
    await tester.tap(find.text('Önizle'));
    await tester.pumpAndSettle();
    expect(find.text('Müşteriler ilanını böyle görecek.'), findsOneWidget);
    expect(find.text('Frambuazlı cheesecake'), findsOneWidget);
    await tester.tap(find.text('Yayınla'));
    await tester.pumpAndSettle();
    expect(find.text('BUGÜNKÜ KAZANÇ (NET)'), findsOneWidget);
  });

  testWidgets('E4 düzenleme: satışı olan ilanda kilit notu ve yayından kaldır dialogu', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantListingEdit('01MOCKLISTING0000000000001'));
    expect(find.text('İlanı düzenle'), findsOneWidget);
    expect(find.text('Satış başladığı için fiyat, tip ve şube değiştirilemez.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('İlanı yayından kaldır'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('İlanı yayından kaldır'));
    await tester.pumpAndSettle();
    expect(find.text('İlanı yayından kaldırmak istiyor musun?'), findsOneWidget);
    expect(find.textContaining('bekleyen siparişi var'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
  });
}
