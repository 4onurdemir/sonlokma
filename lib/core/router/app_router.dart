import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/o1_splash_screen.dart';
import '../../features/auth/presentation/screens/o2_login_screen.dart';
import '../../features/auth/presentation/screens/o2a_forgot_email_screen.dart';
import '../../features/auth/presentation/screens/o2b_forgot_code_screen.dart';
import '../../features/auth/presentation/screens/o2c_new_password_screen.dart';
import '../../features/auth/presentation/screens/o3_register_screen.dart';
import '../../features/auth/presentation/screens/o4_verify_email_screen.dart';
import '../../features/auth/presentation/screens/o5_location_permission_screen.dart';
import '../../features/auth/presentation/screens/o6_suspended_screen.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/discover/presentation/screens/m1_harita_screen.dart';
import '../../features/discover/presentation/screens/m2_liste_screen.dart';
import '../../features/discover/presentation/screens/m3_eve_donus_screen.dart';
import '../../features/listing/presentation/screens/m10_vitrin_screen.dart';
import '../../features/listing/presentation/screens/m4_ilan_detay_screen.dart';
import '../../features/listing/presentation/screens/m5_esnaf_profil_screen.dart';
import '../../features/merchant/presentation/screens/e1_isletme_kaydi_screen.dart';
import '../../features/merchant/presentation/screens/e1a_sube_form_screen.dart';
import '../../features/merchant/presentation/screens/e2_onay_bekleniyor_screen.dart';
import '../../features/merchant/presentation/screens/e3_ana_sayfa_screen.dart';
import '../../features/merchant/presentation/screens/e3a_ilanlarim_screen.dart';
import '../../features/merchant/presentation/screens/e4_ilan_form_screen.dart';
import '../../features/merchant/presentation/screens/e4a_onizleme_screen.dart';
import '../../features/merchant/presentation/screens/e5_teslim_et_screen.dart';
import '../../features/merchant/presentation/screens/e5b_teslim_tamam_screen.dart';
import '../../features/merchant/presentation/screens/e6_siparisler_screen.dart';
import '../../features/merchant/presentation/screens/e6a_siparis_detay_screen.dart';
import '../../features/merchant/presentation/screens/e7_musteriyi_puanla_screen.dart';
import '../../features/merchant/presentation/screens/e8_analitik_screen.dart';
import '../../features/merchant/presentation/screens/e9_isletmem_screen.dart';
import '../../features/merchant/presentation/screens/e9a_isletme_duzenle_screen.dart';
import '../../features/orders/presentation/screens/m6_odeme_screen.dart';
import '../../features/orders/presentation/screens/m6b_siparis_alindi_screen.dart';
import '../../features/orders/presentation/screens/m7_siparislerim_screen.dart';
import '../../features/orders/presentation/screens/m7a_siparis_detay_screen.dart';
import '../../features/orders/presentation/screens/m8_puanla_screen.dart';
import '../../features/orders/presentation/screens/m9_raporla_screen.dart';
import '../../features/profile/presentation/screens/m11_profil_screen.dart';
import '../../features/profile/presentation/screens/m11a_adreslerim_screen.dart';
import '../../features/profile/presentation/screens/m11b_adres_form_screen.dart';
import '../../features/profile/presentation/screens/m11c_analitigim_screen.dart';
import '../../features/profile/presentation/screens/m12_ayarlar_screen.dart';
import 'auth_redirect.dart';
import 'routes.dart';
import 'shells.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  // Oturum değişince yönlendirmeyi yeniden değerlendir.
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    debugLogDiagnostics: false,
    redirect: (context, state) => authRedirect(ref.read(authControllerProvider), state),
    routes: [
      // ---------------- Ortak ----------------
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const O1SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const O2LoginScreen()),
      GoRoute(path: AppRoutes.register, builder: (_, _) => const O3RegisterScreen()),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (_, s) => O4VerifyEmailScreen(
          email: s.uri.queryParameters['e'] ?? '',
          resendIn: int.tryParse(s.uri.queryParameters['s'] ?? ''),
        ),
      ),
      GoRoute(path: AppRoutes.forgot, builder: (_, _) => const O2aForgotEmailScreen()),
      GoRoute(
        path: AppRoutes.forgotCode,
        builder: (_, s) => O2bForgotCodeScreen(email: s.uri.queryParameters['e'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.forgotReset,
        builder: (_, s) =>
            O2cNewPasswordScreen(email: s.uri.queryParameters['e'] ?? '', code: s.uri.queryParameters['c'] ?? ''),
      ),
      GoRoute(path: AppRoutes.locationPermission, builder: (_, _) => const O5LocationPermissionScreen()),
      GoRoute(path: AppRoutes.suspended, builder: (_, _) => const O6SuspendedScreen()),

      // ---------------- Müşteri: 4 sekme ----------------
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => CustomerShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.discover,
                builder: (_, _) => const M1HaritaScreen(),
                routes: [
                  GoRoute(path: 'liste', builder: (_, _) => const M2ListeScreen()),
                  GoRoute(path: 'eve-donus', builder: (_, _) => const M3EveDonusScreen()),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: AppRoutes.showcase, builder: (_, _) => const M10VitrinScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: AppRoutes.orders, builder: (_, _) => const M7SiparislerimScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, _) => const M11ProfilScreen(),
                routes: [GoRoute(path: 'adreslerim', builder: (_, _) => const M11aAdreslerimScreen())],
              ),
            ],
          ),
        ],
      ),

      // ---------------- Müşteri: tam ekran ----------------
      GoRoute(
        path: '/ilan/:id',
        builder: (_, s) => M4IlanDetayScreen(listingId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/isletme/:id',
        builder: (_, s) => M5EsnafProfilScreen(businessId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/odeme/:listingId',
        builder: (_, s) => M6OdemeScreen(listingId: s.pathParameters['listingId']!),
      ),
      GoRoute(
        path: '/siparis/:id',
        builder: (_, s) => M7aSiparisDetayScreen(orderId: s.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'alindi',
            builder: (_, s) => M6bSiparisAlindiScreen(orderId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: 'puanla',
            builder: (_, s) => M8PuanlaScreen(orderId: s.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/raporla/:type/:id',
        builder: (_, s) => M9RaporlaScreen(targetType: s.pathParameters['type']!, targetId: s.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.addressNew, builder: (_, _) => const M11bAdresFormScreen()),
      GoRoute(
        path: '/adres/:id/duzenle',
        builder: (_, s) => M11bAdresFormScreen(addressId: s.pathParameters['id']),
      ),
      GoRoute(path: AppRoutes.myAnalytics, builder: (_, _) => const M11cAnalitigimScreen()),

      // ---------------- Ortak (oturumlu, tam ekran) ----------------
      GoRoute(path: AppRoutes.settings, builder: (_, _) => const M12AyarlarScreen()),

      // ---------------- Esnaf: kayıt/onay ----------------
      GoRoute(path: AppRoutes.merchantRegister, builder: (_, _) => const E1IsletmeKaydiScreen()),
      // `extra: true` → E9'dan (onaylı işletme): taslak yerine doğrudan şube uçlarına yazar.
      GoRoute(
        path: AppRoutes.merchantBranchNew,
        builder: (_, s) => E1aSubeFormScreen(live: s.extra == true),
      ),
      GoRoute(
        path: '/esnaf/sube/:id/duzenle',
        builder: (_, s) => E1aSubeFormScreen(branchId: s.pathParameters['id'], live: s.extra == true),
      ),
      GoRoute(path: AppRoutes.merchantPending, builder: (_, _) => const E2OnayBekleniyorScreen()),

      // ---------------- Esnaf: 5 sekme ----------------
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MerchantShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.merchantHome,
                builder: (_, _) => const E3AnaSayfaScreen(),
                routes: [GoRoute(path: 'ilanlarim', builder: (_, _) => const E3aIlanlarimScreen())],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: AppRoutes.merchantOrders, builder: (_, _) => const E6SiparislerScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: AppRoutes.merchantDeliver, builder: (_, _) => const E5TeslimEtScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: AppRoutes.merchantAnalytics, builder: (_, _) => const E8AnalitikScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: AppRoutes.merchantBusiness, builder: (_, _) => const E9IsletmemScreen())],
          ),
        ],
      ),

      // ---------------- Esnaf: tam ekran ----------------
      GoRoute(path: AppRoutes.merchantBusinessEdit, builder: (_, _) => const E9aIsletmeDuzenleScreen()),
      GoRoute(path: AppRoutes.merchantListingNew, builder: (_, _) => const E4IlanFormScreen()),
      GoRoute(path: AppRoutes.merchantListingPreview, builder: (_, _) => const E4aOnizlemeScreen()),
      GoRoute(
        path: '/esnaf/ilan/:id/duzenle',
        builder: (_, s) => E4IlanFormScreen(listingId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/esnaf/siparis/:id',
        builder: (_, s) => E6aSiparisDetayScreen(orderId: s.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'puanla',
            // Alttan panel: opak sayfa olursa arkadaki ekran çizilmez ve yarı saydam perde siyah görünür.
            pageBuilder: (_, s) => CustomTransitionPage<void>(
              key: s.pageKey,
              opaque: false,
              transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
              child: E7MusteriyiPuanlaScreen(orderId: s.pathParameters['id']!),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/esnaf/teslim/:id/tamam',
        builder: (_, s) => E5bTeslimTamamScreen(orderId: s.pathParameters['id']!),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
