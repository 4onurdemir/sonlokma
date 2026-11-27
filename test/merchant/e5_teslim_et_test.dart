import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/router/routes.dart';

import 'merchant_test_helpers.dart';

void main() {
  setUp(merchantTestSetUp);

  testWidgets('E5: kamera yokken kod ile devam → doğru kod → E5.a → Teslim ettim → E5.b', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantDeliver);
    expect(find.text('Teslim et'), findsWidgets);
    expect(find.text('Bu cihazda kamera kullanılamıyor.'), findsOneWidget);

    await tester.tap(find.text('Kod ile devam et'));
    await tester.pumpAndSettle();
    expect(find.text('Müşterinin uygulamasındaki 4 haneli kodu gir.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '4829');
    await tester.pumpAndSettle();

    expect(find.text('Kod doğrulandı'), findsOneWidget);
    expect(find.text('Elif Y.'), findsOneWidget);
    expect(find.textContaining('dükkânda olduğunu bildirdi'), findsOneWidget);

    await tester.tap(find.text('Teslim ettim'));
    await tester.pumpAndSettle();
    expect(find.text('Teslim edildi!'), findsOneWidget);
    expect(find.text('Müşteriyi puanla'), findsOneWidget);
  });

  testWidgets('E5: yanlış kod → hata metni', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantDeliver);
    await tester.tap(find.text('Kod gir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0000');
    await tester.pumpAndSettle();
    expect(find.textContaining('Kod geçersiz. Müşteriden kodu tekrar iste.'), findsOneWidget);
  });
}
