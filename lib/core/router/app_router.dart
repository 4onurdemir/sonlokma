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
import '../../features/guide/guide_controller.dart';
import '../../features/guide/presentation/coach_marks.dart';
import '../../features/guide/presentation/guide_intro_screen.dart';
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

final routerProvider = Provider<GoRouter>((ref) => buildAppRouter(ref, routes: _routes));

/// Oturum dinleyicisi ve yönlendirmesi bağlı router. Testte gerçek ekranlar yerine yer tutucu rotalarla kurulur.
GoRouter buildAppRouter(Ref ref, {required List<RouteBase> routes}) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);

  late final GoRouter router;
  // Tanıtım görüldü/sıfırlandı: yönlendirmeyi yeniden değerlendir (misafir tanıtımdan O5/Keşfet'e geçer).
  ref.listen(guideControllerProvider.select((g) => g.shouldShowIntro), (_, _) => refresh.value++);
  ref.listen(authControllerProvider, (prev, next) {
    // Oturum kapandı/askıya alındı: açık ipucu turu kalmasın.
    if (!next.isAuthenticated || next.effectiveBlocked != null) dismissCoachMarks();
    // Oturum kapandı (çıkış, hesap silme, 401): misafir bulunduğu ekrana bakılmadan Keşfet'e döner.
    if (prev?.isAuthenticated == true && next.status == AuthStatus.unauthenticated) {
      router.go(homeFor(next));
    } else {
      refresh.value++; // Oturum değişti: yönlendirmeyi yeniden değerlendir.
    }
  });

  router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final controller = ref.read(authControllerProvider.notifier);
      final to = authRedirect(
        auth,
        state,
        returnTo: controller.returnTo,
        showIntro: ref.read(guideControllerProvider).shouldShowIntro,
      );
      controller.returnTo = nextReturnTo(auth, state, to, controller.returnTo);
      return to;
    },
    routes: routes,
  );
  ref.onDispose(router.dispose);
  return router;
}

final _routes = <RouteBase>[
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
  GoRoute(path: AppRoutes.intro, builder: (_, _) => const GuideIntroRoute()),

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
        routes: [
          GoRoute(
            path: AppRoutes.orders,
            builder: (_, _) => const _SessionOnly(child: M7SiparislerimScreen()),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.profile,
            builder: (_, _) => const _SessionOnly(child: M11ProfilScreen()),
            routes: [
              GoRoute(
                path: 'adreslerim',
                builder: (_, _) => const _SessionOnly(child: M11aAdreslerimScreen()),
              ),
            ],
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
];

/// Oturum isteyen sekmeler (Siparişlerim, Profil). Sekmeler çıkıştan sonra da (misafir Keşfet) bellekte kalır;
/// oturum yokken içerik kurulmaz, hesap değişince sıfırdan kurulur (önceki hesabın verisi ve isteği kalmaz).
class _SessionOnly extends ConsumerWidget {
  const _SessionOnly({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(sessionProvider.select((s) => s?.user.id));
    return userId == null ? const SizedBox.shrink() : KeyedSubtree(key: ValueKey(userId), child: child);
  }
}

/// Tanıtım rotası. Bitince/atlanınca bayrak yazılır: ilk açılışta yönlendirme misafiri O5/Keşfet'e geçirir;
/// Ayarlar'dan `push` ile açıldıysa ([AppRoutes.introReplay]) geri dönülür.
class GuideIntroRoute extends ConsumerWidget {
  const GuideIntroRoute({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GuideIntroScreen(
      onDone: () {
        final guide = ref.read(guideControllerProvider.notifier);
        // Önce geri dön: bayrak yönlendirmeyi yeniden değerlendirir, eski yığın (tanıtım üstte) geri gelmesin.
        if (context.canPop()) context.pop();
        guide.markIntroSeen();
      },
    );
  }
}
