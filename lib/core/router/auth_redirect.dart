import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_providers.dart';
import 'routes.dart';

/// Oturum + rol yönlendirmesi (şartname §0.1). Saf fonksiyon: test edilebilir.
String? authRedirect(AuthState auth, GoRouterState state) {
  final loc = state.matchedLocation;

  // O1: oturum durumu bilinmiyor.
  if (auth.status == AuthStatus.unknown) return loc == AppRoutes.splash ? null : AppRoutes.splash;

  // O6: askı/engel.
  if (auth.effectiveBlocked != null) return loc == AppRoutes.suspended ? null : AppRoutes.suspended;

  // Oturum yok.
  if (!auth.isAuthenticated) {
    if (loc == AppRoutes.suspended || loc == AppRoutes.splash) return AppRoutes.login;
    return AppRoutes.publicRoutes.contains(loc) ? null : AppRoutes.login;
  }

  final s = auth.session!;

  // O4: e-posta doğrulanmamış (nadir: doğrulama token'la birlikte gelir).
  if (!s.user.emailVerified) {
    return loc == AppRoutes.verifyEmail ? null : AppRoutes.verifyEmailFor(s.user.email);
  }

  final home = homeFor(auth);
  if (AppRoutes.publicRoutes.contains(loc)) return home;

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

/// Rolün ana ekranı.
String homeFor(AuthState auth) {
  final s = auth.session;
  if (s == null) return AppRoutes.login;
  if (s.isCustomer) return auth.locationPrompted ? AppRoutes.discover : AppRoutes.locationPermission;
  final b = s.business;
  if (b == null) return AppRoutes.merchantRegister;
  return b.isApproved ? AppRoutes.merchantHome : AppRoutes.merchantPending;
}
