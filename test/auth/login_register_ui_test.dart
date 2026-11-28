import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/core/widgets/widgets.dart';
import 'package:gunsonu/features/auth/presentation/screens/o2_login_screen.dart';
import 'package:gunsonu/features/auth/presentation/screens/o3_register_screen.dart';
import 'package:gunsonu/features/auth/presentation/widgets/auth_page.dart';

/// `initial` kök ekran olarak açılır; `/kesfet` üstüne push'lamak için oradaki butona basılır.
Future<void> _pump(WidgetTester tester, {required String initial, Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: '/kesfet',
        builder: (context, _) => Scaffold(
          body: Column(
            children: [
              const Text('KEŞFET'),
              TextButton(onPressed: () => context.push(AppRoutes.login), child: const Text('girişe')),
              TextButton(onPressed: () => context.push(AppRoutes.register), child: const Text('kayda')),
            ],
          ),
        ),
      ),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const O2LoginScreen()),
      GoRoute(path: AppRoutes.register, builder: (_, _) => const O3RegisterScreen()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router, locale: const Locale('tr', 'TR')),
    ),
  );
  // Giriş logosu sonsuz döngüde: pumpAndSettle yerine süreli pump.
  await tester.pump(const Duration(milliseconds: 500));
}

Finder _in(Key card, IconData icon) => find.descendant(of: find.byKey(card), matching: find.byIcon(icon));

const _customer = Key('role-customer');
const _merchant = Key('role-merchant');

void main() {
  group('O2 giriş', () {
    testWidgets('logo ortada, animasyonlu ve RepaintBoundary içinde; kök ekranda geri oku yok', (tester) async {
      await _pump(tester, initial: AppRoutes.login);

      final logo = find.byType(GunSonuLogo);
      expect(logo, findsOneWidget);
      expect(tester.widget<GunSonuLogo>(logo).animated, isTrue);
      expect(find.byType(GunSonuLoader), findsOneWidget, reason: 'açılıştaki animasyon yeniden kullanılır');
      expect(tester.getCenter(logo).dx, moreOrLessEquals(390 / 2, epsilon: 0.5));
      expect(find.ancestor(of: logo, matching: find.byType(RepaintBoundary)), findsWidgets);
      expect(tester.hasRunningAnimations, isTrue, reason: 'logo oynuyor');

      expect(find.byTooltip('Geri'), findsNothing);
      expect(find.text('Giriş yap'), findsNWidgets(2)); // başlık + buton
    });

    testWidgets('yığında geri gidilebiliyorsa geri oku görünür ve önceki ekrana döner', (tester) async {
      await _pump(tester, initial: '/kesfet');
      await tester.tap(find.text('girişe'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(GunSonuLoader), findsOneWidget);
      expect(find.byTooltip('Geri'), findsOneWidget);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.byType(O2LoginScreen), findsNothing);
      expect(find.text('KEŞFET'), findsOneWidget);
    });

    testWidgets('küçük ekranda klavye açıkken taşma yok, form kaydırılabilir', (tester) async {
      await _pump(tester, initial: AppRoutes.login, size: const Size(320, 480));
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.byType(AuthSwitchLink));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(tester.getCenter(find.byType(GunSonuLogo)).dx, moreOrLessEquals(160, epsilon: 0.5));
    });
  });

  group('O3 kayıt rol kartları', () {
    testWidgets('başlangıçta seçili değil: iki kart da boş radyo halkasıyla görünür', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, initial: AppRoutes.register);

      expect(find.text('Nasıl kullanacaksın?'), findsOneWidget);
      expect(find.text('Müşteriyim'), findsOneWidget);
      expect(find.text('Esnafım'), findsOneWidget);
      expect(find.text('Fırsatları bul, satın al'), findsOneWidget);
      expect(find.text('Ürünlerini ilan et, sat'), findsOneWidget);
      for (final card in [_customer, _merchant]) {
        expect(_in(card, Icons.radio_button_unchecked_rounded), findsOneWidget);
        expect(_in(card, Icons.check_circle_rounded), findsNothing);
        expect(tester.getSize(find.byKey(card)).height, greaterThanOrEqualTo(48));
        expect(
          tester.getSemantics(find.byKey(card)),
          isSemantics(isButton: true, isSelected: false, hasTapAction: true),
        );
      }
      expect(find.byTooltip('Geri'), findsNothing, reason: 'kök ekran: geri gidilemez');
      semantics.dispose();
    });

    testWidgets('dokununca seçilir; diğerine dokununca seçim değişir', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, initial: AppRoutes.register);

      await tester.tap(find.byKey(_customer));
      await tester.pumpAndSettle();
      expect(_in(_customer, Icons.check_circle_rounded), findsOneWidget);
      expect(_in(_merchant, Icons.radio_button_unchecked_rounded), findsOneWidget);
      expect(tester.getSemantics(find.byKey(_customer)), isSemantics(isButton: true, isSelected: true));
      expect(tester.getSemantics(find.byKey(_merchant)), isSemantics(isButton: true, isSelected: false));

      await tester.tap(find.byKey(_merchant));
      await tester.pumpAndSettle();
      expect(_in(_merchant, Icons.check_circle_rounded), findsOneWidget);
      expect(_in(_customer, Icons.check_circle_rounded), findsNothing);
      semantics.dispose();
    });

    testWidgets('seçilmeden "Kayıt ol": uyarı çıkar, kartlar hata kenarlığı alır ve görünür olur', (tester) async {
      await _pump(tester, initial: AppRoutes.register, size: const Size(360, 560));
      const error = 'Devam etmek için müşteri ya da esnaf seç.';
      expect(find.text(error), findsNothing);

      final submit = find.widgetWithText(AppButton, 'Kayıt ol');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text(error), findsOneWidget);
      final card = tester.widget<Material>(
        find.descendant(of: find.byKey(_customer), matching: find.byType(Material)).first,
      );
      expect((card.shape! as RoundedRectangleBorder).side.color, AppColors.err);
      final top = tester.getTopLeft(find.byKey(_customer)).dy;
      expect(top, inInclusiveRange(0, 560), reason: 'kartlara kaydırıldı');

      // Seçince uyarı kalkar.
      await tester.tap(find.byKey(_merchant));
      await tester.pumpAndSettle();
      expect(find.text(error), findsNothing);
    });

    testWidgets('yığında geri gidilebiliyorsa geri oku görünür ve döner', (tester) async {
      await _pump(tester, initial: '/kesfet');
      await tester.tap(find.text('kayda'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Geri'), findsOneWidget);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.text('KEŞFET'), findsOneWidget);
    });

    test('açık ve koyu palette kart renkleri okunur kontrastta', () {
      double lum(Color c) {
        double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
        return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
      }

      double contrast(Color a, Color b) {
        final la = lum(a), lb = lum(b);
        return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
      }

      for (final palette in [AppPalette.light, AppPalette.dark]) {
        expect(contrast(palette.heading, palette.accentSoft), greaterThanOrEqualTo(4.5)); // seçili metin/ikon
        expect(contrast(palette.onHeading, palette.heading), greaterThanOrEqualTo(4.5)); // seçili ikon kutusu
        expect(contrast(palette.mute, palette.surface), greaterThanOrEqualTo(4.5)); // seçilmemiş açıklama
        expect(contrast(palette.heading, palette.surface), greaterThanOrEqualTo(4.5)); // seçilmemiş başlık
        expect(contrast(palette.checkboxBorder, palette.surface), greaterThanOrEqualTo(3)); // kenarlık + halka
        expect(contrast(palette.heading, palette.background), greaterThanOrEqualTo(3)); // seçili kenarlık
      }
    });
  });
}
