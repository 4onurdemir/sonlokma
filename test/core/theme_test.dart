import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/app.dart';
import 'package:gunsonu/core/router/app_router.dart';
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/core/theme/theme_controller.dart';
import 'package:gunsonu/features/update/update_service.dart';

/// Bellekte tutan sahte depo (testte güvenli depo eklentisi yok).
class _MemoryStorage extends ThemeModeStorage {
  ThemeMode? saved;

  @override
  Future<ThemeMode> read() async => saved ?? ThemeMode.light;

  @override
  Future<void> write(ThemeMode mode) async => saved = mode;
}

class _NoUpdate extends UpdateService {
  _NoUpdate() : super(dio: Dio(), versionUrl: 'https://sondilim.com/downloads/version.json', currentBuild: 1);

  @override
  Future<UpdateInfo?> check() async => null;
}

/// `const` sayfa: üst widget yeniden çizilse de kendiliğinden yeniden build edilmez.
class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const _ProbeText(),
          TextField(controller: controller),
        ],
      ),
    );
  }
}

class _ProbeText extends StatelessWidget {
  const _ProbeText();

  @override
  Widget build(BuildContext context) => Text('örnek', style: AppTextStyles.body);
}

double _luminance(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Future<_MemoryStorage> _pumpApp(WidgetTester tester, {ThemeMode initial = ThemeMode.light}) async {
  final storage = _MemoryStorage();
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => const _Probe())],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        themeModeStorageProvider.overrideWithValue(storage),
        initialThemeModeProvider.overrideWithValue(initial),
        routerProvider.overrideWithValue(router),
        updateServiceProvider.overrideWithValue(_NoUpdate()),
      ],
      child: const GunSonuApp(),
    ),
  );
  await tester.pumpAndSettle();
  return storage;
}

Color? _probeColor(WidgetTester tester) => tester.widget<Text>(find.text('örnek')).style?.color;

ThemeData _theme(WidgetTester tester) => Theme.of(tester.element(find.text('örnek')));

void main() {
  group('palet', () {
    test('açık palet tasarım değerleriyle birebir', () {
      expect(AppColors.brightness, Brightness.light);
      expect(AppColors.primary, const Color(0xFF4A2419));
      expect(AppColors.heading, const Color(0xFF4A2419));
      expect(AppColors.accent, const Color(0xFFD69A63));
      expect(AppColors.background, const Color(0xFFF8F0E7));
      expect(AppColors.surface, const Color(0xFFFFFAF5));
      expect(AppColors.ink, const Color(0xFF2A1812));
      expect(AppColors.mute, const Color(0xFF7C6256));
      expect(AppTextStyles.h1.color, const Color(0xFF4A2419));
    });

    test('apply: tokenlar ve yazı stilleri koyu palete geçer, geri döner', () {
      expect(AppColors.apply(Brightness.dark), isTrue);
      expect(AppColors.apply(Brightness.dark), isFalse, reason: 'aynı palet: değişiklik yok');
      expect(AppColors.isDark, isTrue);
      expect(AppColors.surface, AppPalette.dark.surface);
      expect(AppColors.ink, AppPalette.dark.ink);
      expect(AppTextStyles.body.color, AppPalette.dark.ink);
      expect(AppTextStyles.h1.color, AppPalette.dark.heading);
      expect(AppColors.accent, AppPalette.light.accent, reason: 'marka vurgusu iki temada aynı');

      expect(AppColors.apply(Brightness.light), isTrue);
      expect(AppColors.surface, const Color(0xFFFFFAF5));
    });

    test('AppTheme.dark() etkin paleti değiştirmeden koyu tema üretir', () {
      final dark = AppTheme.dark();
      expect(AppColors.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, AppPalette.dark.background);
      expect(dark.colorScheme.onSurface, AppPalette.dark.ink);
      expect(dark.textTheme.bodyMedium?.color, AppPalette.dark.ink);
      expect(AppTheme.light().scaffoldBackgroundColor, AppPalette.light.background);
    });

    test('koyu palet: metin/zemin kontrastı WCAG AA (≥ 4.5)', () {
      const p = AppPalette.dark;
      final pairs = <String, (Color, Color)>{
        'ink/surface': (p.ink, p.surface),
        'ink/background': (p.ink, p.background),
        'mute/surface': (p.mute, p.surface),
        'mute/background': (p.mute, p.background),
        'mute/muteSoft': (p.mute, p.muteSoft),
        'heading/surface': (p.heading, p.surface),
        'heading/accentSoft': (p.heading, p.accentSoft),
        'onHeading/heading': (p.onHeading, p.heading),
        'onPrimary/primary': (p.onPrimary, p.primary),
        'accent/primary': (p.accent, p.primary),
        'onAccent/accent': (p.onAccent, p.accent),
        'onControl/control': (p.onControl, p.control),
        'secondary/surface': (p.secondary, p.surface),
        'onSecondary/secondary': (p.onSecondary, p.secondary),
        'noteInk/secondarySoft': (p.noteInk, p.secondarySoft),
        'okInk/okSoft': (p.okInk, p.okSoft),
        'ok/okSoft': (p.ok, p.okSoft),
        'onOk/ok': (p.onOk, p.ok),
        'warnNoteInk/warnSoft': (p.warnNoteInk, p.warnSoft),
        'warnInk/warnSoft': (p.warnInk, p.warnSoft),
        'errInk/errSoft': (p.errInk, p.errSoft),
        'err/surface': (p.err, p.surface),
        'err/errSoft': (p.err, p.errSoft),
        'onErr/err': (p.onErr, p.err),
        'snackText/snack': (p.snackText, p.snack),
      };
      for (final e in pairs.entries) {
        expect(_contrast(e.value.$1, e.value.$2), greaterThanOrEqualTo(4.5), reason: e.key);
      }
      // Yer tutucu ve onay kutusu kenarı: büyük metin / arayüz ögesi eşiği.
      expect(_contrast(p.placeholder, p.surface), greaterThanOrEqualTo(3));
      expect(_contrast(p.checkboxBorder, p.surface), greaterThanOrEqualTo(3));
    });
  });

  group('ThemeModeController', () {
    test('varsayılan açık; set kalıcıdır (yaz → yeni container açılışta okur)', () async {
      final storage = _MemoryStorage();
      final first = ProviderContainer(overrides: [themeModeStorageProvider.overrideWithValue(storage)]);
      addTearDown(first.dispose);
      expect(first.read(themeModeProvider), ThemeMode.light);
      await first.read(themeModeProvider.notifier).set(ThemeMode.dark);
      expect(first.read(themeModeProvider), ThemeMode.dark);
      expect(storage.saved, ThemeMode.dark);

      // Uygulama yeniden açılır: `main` depoyu okur ve ilk değer olarak verir.
      final second = ProviderContainer(
        overrides: [
          themeModeStorageProvider.overrideWithValue(storage),
          initialThemeModeProvider.overrideWithValue(await storage.read()),
        ],
      );
      addTearDown(second.dispose);
      expect(second.read(themeModeProvider), ThemeMode.dark);

      // Ön yükleme yapılmadıysa `load` aynı değeri getirir.
      final third = ProviderContainer(overrides: [themeModeStorageProvider.overrideWithValue(storage)]);
      addTearDown(third.dispose);
      expect(third.read(themeModeProvider), ThemeMode.light);
      await third.read(themeModeProvider.notifier).load();
      expect(third.read(themeModeProvider), ThemeMode.dark);
    });
  });

  group('ThemeModeStorage', () {
    setUp(TestWidgetsFlutterBinding.ensureInitialized);

    Future<ThemeMode> readWith(Map<String, String> stored) {
      FlutterSecureStorage.setMockInitialValues(stored);
      return ThemeModeStorage().read();
    }

    test('kayıt yok → açık', () async => expect(await readWith({}), ThemeMode.light));
    test('eski "system" kaydı → açık', () async => expect(await readWith({'theme_mode': 'system'}), ThemeMode.light));
    test('"light" → açık', () async => expect(await readWith({'theme_mode': 'light'}), ThemeMode.light));
    test('"dark" → koyu', () async => expect(await readWith({'theme_mode': 'dark'}), ThemeMode.dark));
    test('bozuk kayıt → açık', () async => expect(await readWith({'theme_mode': 'x'}), ThemeMode.light));

    test('write → read aynı değeri verir', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final storage = ThemeModeStorage();
      await storage.write(ThemeMode.dark);
      expect(await storage.read(), ThemeMode.dark);
      await storage.write(ThemeMode.light);
      expect(await storage.read(), ThemeMode.light);
    });
  });

  group('GunSonuApp', () {
    testWidgets('kip koyu yapılınca koyu tema + const sayfa yeniden çizilir, durum korunur', (tester) async {
      final storage = await _pumpApp(tester);
      expect(_theme(tester).brightness, Brightness.light);
      expect(_probeColor(tester), AppPalette.light.ink);

      await tester.enterText(find.byType(TextField), 'yarım form');
      final state = tester.state(find.byType(_Probe));
      final container = ProviderScope.containerOf(tester.element(find.byType(GunSonuApp)));
      await container.read(themeModeProvider.notifier).set(ThemeMode.dark);
      await tester.pump();

      expect(_theme(tester).brightness, Brightness.dark);
      expect(_theme(tester).scaffoldBackgroundColor, AppPalette.dark.background);
      expect(AppColors.isDark, isTrue);
      expect(_probeColor(tester), AppPalette.dark.ink, reason: 'const sayfa yeni paletle yeniden çizilmeli');
      expect(storage.saved, ThemeMode.dark);
      expect(tester.state(find.byType(_Probe)), same(state), reason: 'State korunmalı');
      expect(find.text('yarım form'), findsOneWidget);

      await container.read(themeModeProvider.notifier).set(ThemeMode.light);
      await tester.pump();
      expect(_theme(tester).brightness, Brightness.light);
      expect(_probeColor(tester), AppPalette.light.ink);
    });

    testWidgets('kayıtlı tercih koyu: ilk kare koyu paletle çizilir', (tester) async {
      await _pumpApp(tester, initial: ThemeMode.dark);
      expect(_theme(tester).brightness, Brightness.dark);
      expect(_probeColor(tester), AppPalette.dark.ink);
    });

    testWidgets('varsayılan: telefon koyu modda olsa da açık açılır ve açık kalır', (tester) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await _pumpApp(tester);
      expect(_theme(tester).brightness, Brightness.light);
      expect(_probeColor(tester), AppPalette.light.ink);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pump();
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pump();
      expect(_theme(tester).brightness, Brightness.light);
      expect(_probeColor(tester), AppPalette.light.ink);
    });

    testWidgets('eski "system" değeri gelse de açık çizilir', (tester) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await _pumpApp(tester, initial: ThemeMode.system);
      expect(_theme(tester).brightness, Brightness.light);
      expect(_probeColor(tester), AppPalette.light.ink);
    });

    testWidgets('kip koyu: telefon açık modda olsa da koyu kalır', (tester) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await _pumpApp(tester, initial: ThemeMode.dark);
      expect(_theme(tester).brightness, Brightness.dark);
      expect(_probeColor(tester), AppPalette.dark.ink);
    });
  });
}
