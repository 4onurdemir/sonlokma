import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_providers.dart';
import 'routes.dart';

/// Oturum + rol yönlendirmesi (şartname §0.1). Saf fonksiyon: test edilebilir.
///
/// Oturumsuz kullanıcı misafirdir: Keşfet, Vitrin, ilan ve esnaf profili açık; başka her rota girişe gider.
/// [returnTo]: misafirin girişten önce istediği rota ([nextReturnTo]); müşteri oturumu açılınca oraya gidilir.
/// [showIntro]: ilk açılış tanıtımı henüz görülmedi (`GuideState.shouldShowIntro`); yalnız misafire zorlanır.
String? authRedirect(AuthState auth, GoRouterState state, {String? returnTo, bool showIntro = false}) {
  final loc = state.matchedLocation;
  // Ayarlar'dan yeniden açılan tanıtım: oturumluya da açık, kimseye zorlanmaz.
  final introReplay = loc == AppRoutes.intro && state.uri.queryParameters.containsKey(AppRoutes.introReplayParam);

  // O1: oturum durumu bilinmiyor.
  if (auth.status == AuthStatus.unknown) return loc == AppRoutes.splash ? null : AppRoutes.splash;

  // O6: askı/engel.
  if (auth.effectiveBlocked != null) return loc == AppRoutes.suspended ? null : AppRoutes.suspended;

  // Misafir.
  if (!auth.isAuthenticated) {
    // İlk açılış: O5/Keşfet'ten önce tanıtım (bir kez). Görüldüyse tanıtım rotası ana ekrana döner.
    if (showIntro) return loc == AppRoutes.intro ? null : AppRoutes.intro;
    if (loc == AppRoutes.intro && !introReplay) return homeFor(auth);
    if (loc == AppRoutes.splash || loc == AppRoutes.suspended) return homeFor(auth);
    return AppRoutes.guestCanOpen(loc) ? null : AppRoutes.login;
  }

  final s = auth.session!;

  // O4: e-posta doğrulanmamış (nadir: doğrulama token'la birlikte gelir).
  if (!s.user.emailVerified) {
    return loc == AppRoutes.verifyEmail ? null : AppRoutes.verifyEmailFor(s.user.email);
  }

  // Kaldığı yere dönüş. Yığında giriş ekranı `push` ile dururken yenileme alttaki rotayla değerlendirilir;
  // bu yüzden hedef yalnız giriş rotalarında değil her yerde uygulanır.
  if (returnTo != null && s.isCustomer && returnTo != state.uri.toString()) return returnTo;

  final home = homeFor(auth);
  if (AppRoutes.publicRoutes.contains(loc)) return home;
  if (loc == AppRoutes.intro) return introReplay ? null : home;

  // Ayarlar iki role de açık (işletmesi olmayan / onay bekleyen esnaf dahil).
  if (loc == AppRoutes.settings) return null;

  final isMerchantRoute = loc.startsWith(AppRoutes.merchantPrefix);

  if (s.isCustomer) {
    return isMerchantRoute ? home : null;
  }

  // Esnaf
  if (!isMerchantRoute) return home;
  final business = s.business;
  if (business == null) {
    // İşletme kaydı yok → yalnız E1 ve şube formu.
    return (loc == AppRoutes.merchantRegister || loc.startsWith('/esnaf/sube')) ? null : AppRoutes.merchantRegister;
  }
  if (!business.isApproved) {
    // İnceleniyor/reddedildi → E2 (reddedilince E1'de düzelt).
    const allowed = {AppRoutes.merchantPending, AppRoutes.merchantRegister};
    return (allowed.contains(loc) || loc.startsWith('/esnaf/sube')) ? null : AppRoutes.merchantPending;
  }
  return null;
}

/// Dönüş hedefinin bu yönlendirme kararından ([redirect] = [authRedirect] sonucu) sonraki değeri.
String? nextReturnTo(AuthState auth, GoRouterState state, String? redirect, String? current) {
  if (auth.status == AuthStatus.unknown || auth.effectiveBlocked != null) return current;
  if (!auth.isAuthenticated) {
    // Misafir hesap gerektiren rotaya gitti: girişten sonra oraya dönülür.
    if (redirect == AppRoutes.login) return state.uri.toString();
    // Giriş akışından çıkıp açık bir ekrana geçti (vazgeçti): bayat hedef kalmasın.
    final loc = state.matchedLocation;
    return redirect == null && !AppRoutes.publicRoutes.contains(loc) && loc != AppRoutes.intro ? null : current;
  }
  // Oturum açıldı: hedef kullanıldı (esnafta atıldı). E-posta doğrulaması (O4) bitene kadar bekler.
  return auth.session!.user.emailVerified ? null : current;
}

/// Misafir kapısı (rota olmayan eylemler: raporla, alt menü sekmesi). Oturum varsa `true`; yoksa giriş ekranını
/// kaldığı ekranın üstüne açar (geri ile dönülür), girişten sonra [returnTo]'ya gidilir ve `false` döner.
/// Rota açan eylemlerde gerekmez: misafir `context.push(AppRoutes.checkout(id))` derse yönlendirme aynısını yapar.
bool requireLogin(BuildContext context, {required String returnTo}) {
  final container = ProviderScope.containerOf(context, listen: false);
  if (container.read(sessionProvider) != null) return true;
  container.read(authControllerProvider.notifier).returnTo = returnTo;
  context.push(AppRoutes.login);
  return false;
}

/// Rolün ana ekranı. Misafir müşteriyle aynı yerden başlar (ilk kez O5, sonra Keşfet).
String homeFor(AuthState auth) {
  final s = auth.session;
  if (s == null || s.isCustomer) return auth.locationPrompted ? AppRoutes.discover : AppRoutes.locationPermission;
  final b = s.business;
  if (b == null) return AppRoutes.merchantRegister;
  return b.isApproved ? AppRoutes.merchantHome : AppRoutes.merchantPending;
}
