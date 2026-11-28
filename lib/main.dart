import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'core/config/app_info.dart';
import 'app.dart';
import 'core/config/env.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'tr_TR';
  await initializeDateFormatting('tr_TR');
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Sürüm bilgisi ve tema tercihi birlikte okunur: ilk kare doğru temayla çizilir.
  final themeModeFuture = ThemeModeStorage().read();
  await AppInfo.load();
  final themeMode = await themeModeFuture;
  final brightness = effectiveBrightness(themeMode, WidgetsBinding.instance.platformDispatcher.platformBrightness);
  AppColors.apply(brightness);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.overlayStyle(brightness));
  debugPrint('${AppInfo.name} ${AppInfo.buildNumber} · API ${AppEnv.apiBase} · MOCK=${AppEnv.useMock}');
  runApp(
    ProviderScope(
      overrides: [initialThemeModeProvider.overrideWithValue(themeMode)],
      child: const GunSonuApp(),
    ),
  );
}
