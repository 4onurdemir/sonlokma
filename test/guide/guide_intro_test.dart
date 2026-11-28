import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/widgets/widgets.dart';
import 'package:gunsonu/features/guide/presentation/guide_intro_screen.dart';

import 'guide_test_helpers.dart';

const _titles = [
  'Gün sonunda kalan lezzetler, indirimle',
  'Yakınındaki fırsatları bul',
  'Uygulamadan öde',
  'Dükkândan QR ile al',
];

void main() {
  testWidgets('4 sayfa: İleri sayfa değiştirir, son sayfada Başla → onDone', (tester) async {
    var done = 0;
    await pumpGuide(tester, GuideIntroScreen(onDone: () => done++));

    expect(find.byType(GunSonuLogo), findsOneWidget);
    for (var i = 0; i < _titles.length; i++) {
      expect(find.text(_titles[i]), findsOneWidget);
      if (i < _titles.length - 1) {
        expect(find.text('Başla'), findsNothing);
        await tester.tap(find.text('İleri'));
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('İleri'), findsNothing);
    expect(done, 0);
    await tester.tap(find.text('Başla'));
    expect(done, 1);
  });

  testWidgets('Atla → onDone', (tester) async {
    var done = 0;
    await pumpGuide(tester, GuideIntroScreen(onDone: () => done++));
    await tester.tap(find.text('Atla'));
    expect(done, 1);
  });

  testWidgets('geri tuşu önceki sayfaya döner', (tester) async {
    await pumpGuide(tester, GuideIntroScreen(onDone: () {}));
    await tester.tap(find.text('İleri'));
    await tester.pumpAndSettle();
    expect(find.text(_titles[1]), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_titles[0]), findsOneWidget);
    expect(find.byType(GuideIntroScreen), findsOneWidget);
  });

  testWidgets('küçük ekran + %130 yazıda taşma yok', (tester) async {
    await pumpGuide(
      tester,
      MediaQuery(
        data: const MediaQueryData(size: Size(320, 480), textScaler: TextScaler.linear(1.3)),
        child: GuideIntroScreen(onDone: () {}),
      ),
      size: const Size(320, 480),
      dpr: 1,
    );
    for (var i = 0; i < _titles.length - 1; i++) {
      await tester.tap(find.text('İleri'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Başla'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
