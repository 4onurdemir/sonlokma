import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../../features/guide/presentation/coach_marks.dart';
import '../widgets/app_snackbar.dart';
import 'app_router.dart';
import 'auth_redirect.dart';
import 'routes.dart';

/// Sistem geri tuşu / kenardan geri hareketi için tek merkez.
///
/// Önce go_router dener (açık sheet/dialog, ekranın kendi `PopScope`'u, sekme içi yığın, `push` edilmiş ekran).
/// Hiçbiri geri gidemiyorsa uygulamadan çıkmak yerine:
/// - ilk sekmenin kökünde (Keşfet / esnaf Ana sayfa): "Çıkmak için tekrar geri bas"; 2 sn içinde ikincisi çıkar,
/// - başka her yerde (diğer sekme kökleri, `go` ile açılmış yığınsız tam ekran): rolün ana ekranına döner,
/// - ana ekranın kendisi sekme değilse (E1, E2, O5) ya da oturum durumu yönlendirmeyi kilitliyorsa: çıkar.
/// Misafirin ana ekranı da Keşfet: `go` ile açılmış giriş ekranında ya da girişten sonra dönülen hedefte geri → Keşfet.
class AppBackButtonDispatcher extends RootBackButtonDispatcher {
  AppBackButtonDispatcher(this._ref);
  final Ref _ref;

  static const exitWindow = Duration(seconds: 2);
  DateTime? _exitAskedAt;

  @override
  Future<bool> didPopRoute() async {
    // İpucu turu açıksa geri yalnız onu kapatır (rota değişmez, uygulamadan çıkılmaz).
    if (dismissCoachMarks()) return true;
    if (await super.didPopRoute()) return true;
    return _handleUnhandledBack();
  }

  /// `false` dönerse Flutter `SystemNavigator.pop()` çağırır (uygulama kapanır).
  bool _handleUnhandledBack() {
    final auth = _ref.read(authControllerProvider);
    // Açılış, askı ve e-posta doğrulama: yönlendirme zaten bu ekrana kilitli; geri = çıkış.
    if (auth.status == AuthStatus.unknown || auth.effectiveBlocked != null) return false;
    if (auth.session?.user.emailVerified == false) return false;

    final router = _ref.read(routerProvider);
    final location = router.routerDelegate.currentConfiguration.uri.path;

    if (location == AppRoutes.discover || location == AppRoutes.merchantHome) {
      final now = DateTime.now();
      final askedAt = _exitAskedAt;
      if (askedAt != null && now.difference(askedAt) < exitWindow) {
        AppSnack.hide();
        return false;
      }
      _exitAskedAt = now;
      AppSnack.show('Çıkmak için tekrar geri bas', duration: exitWindow);
      return true;
    }

    final home = homeFor(auth);
    // İlk açılış tanıtımı (ilk sayfa): yönlendirme buraya kilitli; geri = çıkış.
    if (location == home || location == AppRoutes.intro) return false;
    router.go(home);
    return true;
  }
}

final appBackButtonDispatcherProvider = Provider<AppBackButtonDispatcher>(AppBackButtonDispatcher.new);

/// Android 13+ (predictive back): Flutter, geri hareketini yalnız "framework ele alır" dediğinde alır; yoksa sistem
/// activity'yi doğrudan kapatır. Kökte de karar bizde ([AppBackButtonDispatcher]) olduğundan her zaman biz alırız.
bool alwaysHandleBack(NavigationNotification notification) {
  SystemNavigator.setFrameworkHandlesBack(true);
  return true;
}
