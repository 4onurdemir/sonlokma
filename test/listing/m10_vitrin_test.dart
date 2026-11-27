import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/features/listing/data/showcase_mock_repository.dart';
import 'package:gunsonu/features/listing/presentation/screens/m10_vitrin_screen.dart';
import 'package:gunsonu/features/listing/providers/showcase_providers.dart';

class _EmptyRepo implements ShowcaseRepository {
  @override
  Future<Showcase> showcase(ShowcasePeriod period) async => const Showcase(entries: []);
}

Future<void> _pump(WidgetTester tester, ShowcaseRepository repo) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => const M10VitrinScreen())],
    errorBuilder: (_, s) => Scaffold(body: Text('ROUTE ${s.uri}')),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [showcaseRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('M10 açılır: kürsü + satırlar + alt not', (tester) async {
    await _pump(tester, MockShowcaseRepository(delay: Duration.zero));
    expect(find.text('Vitrin'), findsOneWidget);
    expect(find.text('Haftalık'), findsOneWidget);
    expect(find.text('Lale Pastanesi'), findsOneWidget);
    expect(find.text('★ 4,9'), findsOneWidget);
    expect(find.text('Kampüs Kahve Evi'), findsOneWidget);
    expect(find.textContaining('en az 5 değerlendirme'), findsOneWidget);
  });

  testWidgets('M10 Aylık sekmesi listeyi yeniler', (tester) async {
    await _pump(tester, MockShowcaseRepository(delay: Duration.zero));
    expect(find.text('48 değ.'), findsOneWidget);
    await tester.tap(find.text('Aylık'));
    await tester.pumpAndSettle();
    expect(find.text('48 değ.'), findsNothing);
    expect(find.text('183 değ.'), findsOneWidget); // Hacı Usta 61 × 3, birinci sırada
  });

  testWidgets('M10 satıra dokununca esnaf profiline gider', (tester) async {
    await _pump(tester, MockShowcaseRepository(delay: Duration.zero));
    await tester.tap(find.text('Kampüs Kahve Evi'));
    await tester.pumpAndSettle();
    expect(find.text('ROUTE /isletme/01MOCKBUSINESS000000000004'), findsOneWidget);
  });

  testWidgets('M10 boş dönem metni', (tester) async {
    await _pump(tester, _EmptyRepo());
    expect(find.text('Bu dönemde listeye girecek kadar değerlendirme yok.'), findsOneWidget);
  });
}
