import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_info.dart';
import 'core/router/app_router.dart';
import 'core/router/back_handler.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'core/widgets/app_snackbar.dart';
import 'features/update/update_dialog.dart';

/// Tema kipine ve (kip = sistem ise) platform parlaklığına göre etkin parlaklık.
Brightness effectiveBrightness(ThemeMode mode, Brightness platform) => switch (mode) {
  ThemeMode.light => Brightness.light,
  ThemeMode.dark => Brightness.dark,
  ThemeMode.system => platform,
};

class GunSonuApp extends ConsumerStatefulWidget {
  const GunSonuApp({super.key});

  @override
  ConsumerState<GunSonuApp> createState() => _GunSonuAppState();
}

class _GunSonuAppState extends ConsumerState<GunSonuApp> with WidgetsBindingObserver {
  late final ThemeData _light = AppTheme.light();
  late final ThemeData _dark = AppTheme.dark();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // İlk build'den önce: ilk karede yanlış palet görünmesin.
    AppColors.apply(_brightness(ref.read(themeModeProvider)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Brightness _brightness(ThemeMode mode) =>
      effectiveBrightness(mode, WidgetsBinding.instance.platformDispatcher.platformBrightness);

  @override
  void didChangePlatformBrightness() => _syncPalette(ref.read(themeModeProvider));

  /// Palet değiştiyse bütün ağacı yeniden çizdirir. Token'lar `Theme.of` üstünden değil global
  /// paletten okunduğu ve sayfalar `const` olduğu için üst widget'ın rebuild'i alta inmez; hot
  /// reload'un yaptığı gibi her element kirli işaretlenir (State, kaydırma, rota yığını korunur).
  void _syncPalette(ThemeMode mode) {
    if (!AppColors.apply(_brightness(mode))) return;
    void markAll() {
      void visit(Element element) {
        element.markNeedsBuild();
        element.visitChildren(visit);
      }

      WidgetsBinding.instance.rootElement?.visitChildren(visit);
    }

    // Build/layout/paint sürerken element işaretlenemez: kare bitince işaretle.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => markAll());
      SchedulerBinding.instance.scheduleFrame();
    } else {
      markAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(themeModeProvider, (_, mode) => _syncPalette(mode));
    final router = ref.watch(routerProvider);
    final mode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: _light,
      darkTheme: _dark,
      themeMode: mode,
      // Token'lar anında değişir; Material temasının 200 ms'lik geçişi yarım boyalı kare üretmesin.
      themeAnimationDuration: Duration.zero,
      // routerConfig yerine parçalar: geri tuşu AppBackButtonDispatcher'dan geçsin (core/router/back_handler.dart).
      routerDelegate: router.routerDelegate,
      routeInformationParser: router.routeInformationParser,
      routeInformationProvider: router.routeInformationProvider,
      backButtonDispatcher: ref.watch(appBackButtonDispatcherProvider),
      onNavigationNotification: alwaysHandleBack,
      scaffoldMessengerKey: rootMessengerKey,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // Sistem yazı boyutu tasarımı bozmasın (en çok %130).
        final mq = MediaQuery.of(context);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          // Üst barsız ekranlarda da sistem çubukları temayla uyumlu olsun.
          value: AppTheme.overlayStyle(Theme.of(context).brightness),
          child: MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
            child: UpdateGate(child: child!),
          ),
        );
      },
    );
  }
}
