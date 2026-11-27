import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/core/widgets/app_snackbar.dart';

/// Ekranı gerçek tema + tr yerel ayarı + GoRouter içinde açar. Bilinmeyen rotaya gidiş
/// `ROUTE <yol>` metniyle görünür (gezinme doğrulaması için).
Future<void> pumpScreen(WidgetTester tester, Widget screen, {List<Override> overrides = const []}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => screen)],
    errorBuilder: (_, s) => Scaffold(body: Text('ROUTE ${s.uri}')),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        scaffoldMessengerKey: rootMessengerKey,
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}
