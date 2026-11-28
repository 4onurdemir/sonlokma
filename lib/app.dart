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

class GunSonuApp extends ConsumerStatefulWidget {
  const GunSonuApp({super.key});

  @override
  ConsumerState<GunSonuApp> createState() => _GunSonuAppState();
}

class _GunSonuAppState extends ConsumerState<GunSonuApp> {
  late final ThemeData _light = AppTheme.light();
  late final ThemeData _dark = AppTheme.dark();

  @override
  void initState() {
    super.initState();
    // İlk build'den önce: ilk karede yanlış palet görünmesin.
    AppColors.apply(themeBrightness(ref.read(themeModeProvider)));
  }

  /// Palet değiştiyse bütün ağacı yeniden çizdirir. Token'lar `Theme.of` üstünden değil global
  /// paletten okunduğu ve sayfalar `const` olduğu için üst widget'ın rebuild'i alta inmez; hot
  /// reload'un yaptığı gibi her element kirli işaretlenir (State, kaydırma, rota yığını korunur).
  void _syncPalette(ThemeMode mode) {
    if (!AppColors.apply(themeBrightness(mode))) return;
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
    final dark = ref.watch(themeModeProvider.select((m) => m == ThemeMode.dark));
    return MaterialApp.router(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: _light,
      darkTheme: _dark,
      // Telefonun koyu modu izlenmez: koyu yalnız kullanıcı Ayarlar'dan seçerse.
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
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
