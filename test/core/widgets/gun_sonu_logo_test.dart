import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/widgets/gun_sonu_logo.dart';

Widget _wrap(Widget child, {bool reduceMotion = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: reduceMotion),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: child),
  ),
);

void main() {
  testWidgets('statik logo çizilir, animasyon kurmaz', (tester) async {
    await tester.pumpWidget(_wrap(const GunSonuLogo(size: 120)));
    expect(find.byType(GunSonuLogo), findsOneWidget);
    expect(find.byType(GunSonuLoader), findsNothing);
    expect(tester.getSize(find.byType(GunSonuLogo)), const Size(120, 120));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('yükleyici tüm döngü boyunca hatasız kare üretir ve kapanınca ticker durur', (tester) async {
    await tester.pumpWidget(_wrap(const GunSonuLoader()));
    expect(tester.getSize(find.byType(GunSonuLoader)), const Size(48, 48));
    expect(find.bySemanticsLabel('Yükleniyor'), findsOneWidget);
    // 4,8 sn'lik ana döngüyü (açılış, ışık, buhar, kapanış, sekme) ve bir sonraki turun başını kapsa.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 130));
      expect(tester.takeException(), isNull);
    }
    expect(tester.binding.hasScheduledFrame, isTrue); // sonsuz döngü

    await tester.pumpWidget(_wrap(const SizedBox()));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse); // controller dispose edildi
  });

  testWidgets('animated: true ve azaltılmış hareket', (tester) async {
    await tester.pumpWidget(_wrap(const GunSonuLogo(size: 96, animated: true), reduceMotion: true));
    expect(find.byType(GunSonuLoader), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.takeException(), isNull);
  });
}
