import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/features/guide/guide_keys.dart';
import 'package:gunsonu/features/guide/presentation/coach_marks.dart';

import 'guide_test_helpers.dart';

void main() {
  late GlobalKey a, b, missing;
  late BuildContext ctx;
  late int overlayBase;

  int entries(WidgetTester tester) => tester.widgetList(find.byType(CustomPaint)).length;

  Future<void> pumpHost(WidgetTester tester, {Size size = const Size(1080, 2400), double dpr = 2.5}) async {
    a = GlobalKey();
    b = GlobalKey();
    missing = GlobalKey();
    await pumpGuide(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) {
            ctx = context;
            return Column(
              children: [
                SizedBox(key: a, width: 120, height: 48, child: const Text('hedef A')),
                const Spacer(),
                SizedBox(key: b, width: 120, height: 48, child: const Text('hedef B')),
              ],
            );
          },
        ),
      ),
      size: size,
      dpr: dpr,
    );
    overlayBase = entries(tester);
  }

  List<CoachStep> steps() => [
    CoachStep(key: a, title: 'Bir', body: 'Birinci ipucu.'),
    CoachStep(key: missing, title: 'Yok', body: 'Ağaçta olmayan hedef.'),
    CoachStep(key: b, title: 'İki', body: 'İkinci ipucu.'),
  ];

  testWidgets('İleri → Tamam: olmayan hedef atlanır, bitince overlay kalkar', (tester) async {
    await pumpHost(tester);
    bool? shown;
    showCoachMarks(ctx, steps()).then((v) => shown = v);
    await tester.pumpAndSettle();

    expect(find.text('Bir'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('Tamam'), findsNothing);
    // Hedef üstte → balon altında.
    expect(tester.getTopLeft(find.text('Bir')).dy, greaterThan(tester.getBottomLeft(find.byKey(a)).dy));

    await tester.tap(find.text('İleri'));
    await tester.pumpAndSettle();
    expect(find.text('Yok'), findsNothing);
    expect(find.text('İki'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);
    // Hedef altta → balon üstünde.
    expect(tester.getBottomLeft(find.text('Tamam')).dy, lessThan(tester.getTopLeft(find.byKey(b)).dy));
    expect(shown, isNull);

    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    expect(shown, isTrue);
    expect(find.text('İki'), findsNothing);
    expect(entries(tester), overlayBase);
  });

  testWidgets('Atla kapatır; karartmaya dokunmak ilerletmez', (tester) async {
    await pumpHost(tester);
    var done = false;
    showCoachMarks(ctx, steps()).then((_) => done = true);
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(200, 500));
    await tester.pumpAndSettle();
    expect(find.text('Bir'), findsOneWidget);
    expect(done, isFalse);

    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(find.text('Bir'), findsNothing);
    expect(entries(tester), overlayBase);
  });

  testWidgets('dismissCoachMarks turu kapatır; aynı anda ikinci tur açılmaz', (tester) async {
    await pumpHost(tester);
    var done = false;
    showCoachMarks(ctx, steps()).then((_) => done = true);
    await tester.pumpAndSettle();
    expect(await showCoachMarks(ctx, steps()), isFalse);

    expect(dismissCoachMarks(), isTrue);
    await tester.pumpAndSettle();
    expect(dismissCoachMarks(), isFalse);
    expect(done, isTrue);
    expect(find.text('Bir'), findsNothing);
    expect(find.text('hedef A'), findsOneWidget);
    expect(entries(tester), overlayBase);
  });

  testWidgets('hiç geçerli hedef yoksa overlay eklenmez', (tester) async {
    await pumpHost(tester);
    final shown = await showCoachMarks(ctx, [CoachStep(key: missing, title: 'Yok', body: 'Yok.')]);
    await tester.pump();
    expect(shown, isFalse);
    expect(find.text('Yok'), findsNothing);
    expect(entries(tester), overlayBase);
  });

  testWidgets('dar ekran + %130 yazıda balon taşmaz', (tester) async {
    await pumpHost(tester, size: const Size(320, 480), dpr: 1);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    showCoachMarks(ctx, steps());
    await tester.pumpAndSettle();
    await tester.tap(find.text('İleri'));
    await tester.pumpAndSettle();
    expect(find.text('Tamam'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
  });

  test('hazır adımlar: müşteri 4, esnaf 3; anahtarlar benzersiz', () {
    final customer = customerCoachSteps();
    final merchant = merchantCoachSteps();
    expect(customer.map((s) => s.key), [
      GuideKeys.discoverSearch,
      GuideKeys.listingCard,
      GuideKeys.locationHeader,
      GuideKeys.ordersTab,
    ]);
    expect(merchant.map((s) => s.key), [GuideKeys.createListing, GuideKeys.deliverTab, GuideKeys.businessTab]);
    expect({...customer.map((s) => s.key), ...merchant.map((s) => s.key)}, hasLength(7));
  });
}
