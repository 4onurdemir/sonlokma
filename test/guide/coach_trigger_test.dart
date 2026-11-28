import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/app.dart';
import 'package:gunsonu/core/api/api_client.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/core/router/app_router.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/core/router/shells.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';
import 'package:gunsonu/features/guide/guide_controller.dart';
import 'package:gunsonu/features/guide/guide_keys.dart';
import 'package:gunsonu/features/guide/presentation/coach_trigger.dart';
import 'package:gunsonu/features/merchant/providers/merchant_providers.dart';
import 'package:gunsonu/features/orders/providers/orders_providers.dart';
import 'package:gunsonu/features/update/update_service.dart';

import 'guide_test_helpers.dart';

AuthState _session({required bool merchant}) => AuthState(
  status: AuthStatus.authenticated,
  locationPrompted: true,
  session: AppSession(
    user: const AppUser(id: '1', name: 'Elif', email: 'e@x.com', emailVerified: true),
    profile: AppProfile(
      role: merchant ? const LabeledValue(AppRole.merchant, 'Esnaf') : const LabeledValue(AppRole.customer, 'Müşteri'),
      status: const LabeledValue(AccountStatus.active, 'Aktif'),
    ),
    business: merchant
        ? const SessionBusiness(
            id: 'b1',
            displayName: 'Lale Pastanesi',
            status: LabeledValue(BusinessStatus.approved, 'Onaylandı'),
          )
        : null,
  ),
);

const _guest = AuthState(status: AuthStatus.unauthenticated, locationPrompted: true);

class _FakeAuth extends AuthController {
  _FakeAuth(this._initial);
  final AuthState _initial;
  @override
  AuthState build() => _initial;

  void set(AuthState next) => state = next;
}

GoRoute _page(String path) => GoRoute(
  path: path,
  builder: (_, s) => Scaffold(body: Center(child: Text('ekran:${s.matchedLocation}'))),
);

StatefulShellBranch _branch(String path) => StatefulShellBranch(routes: [_page(path)]);

/// Gerçek kabuk (GunSonuApp + gerçek alt menüler + gerçek yönlendirme ve geri tuşu); ana ekranlar tetikleyicili
/// yer tutucu.
final _routes = <RouteBase>[
  _page(AppRoutes.login),
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => CustomerShell(navigationShell: shell),
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.discover,
            builder: (_, _) => CoachTrigger(
              role: GuideRole.customer,
              location: AppRoutes.discover,
              child: Scaffold(
                body: Column(
                  children: [
                    SizedBox(key: GuideKeys.discoverSearch, height: 44, child: const Text('arama')),
                    const Text('ekran:/kesfet'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      _branch(AppRoutes.showcase),
      _branch(AppRoutes.orders),
      _branch(AppRoutes.profile),
    ],
  ),
  _page('/ilan/:id'),
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => MerchantShell(navigationShell: shell),
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.merchantHome,
            builder: (_, _) => CoachTrigger(
              role: GuideRole.merchant,
              location: AppRoutes.merchantHome,
              child: Scaffold(
                body: Center(
                  child: SizedBox(key: GuideKeys.createListing, height: 48, child: const Text('ilan oluştur')),
                ),
              ),
            ),
          ),
        ],
      ),
      _branch(AppRoutes.merchantOrders),
      _branch(AppRoutes.merchantDeliver),
      _branch(AppRoutes.merchantAnalytics),
      _branch(AppRoutes.merchantBusiness),
    ],
  ),
];

class _App {
  _App(this.tester, this.container, this.platformCalls);
  final WidgetTester tester;
  final ProviderContainer container;
  final List<String> platformCalls;

  GoRouter get router => container.read(routerProvider);
  GuideState get guide => container.read(guideControllerProvider);
  bool get tourOpen => find.text('Atla').evaluate().isNotEmpty;

  /// Tetikleyicinin gecikmesi + balonun belirmesi.
  Future<void> waitTrigger() async {
    await tester.pump(CoachTrigger.delay + const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
  }
}

Future<_App> _pump(WidgetTester tester, AuthState auth, {bool loadGuide = true}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  final platformCalls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    platformCalls.add(call.method);
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

  final container = ProviderContainer(
    overrides: [
      tokenStorageProvider.overrideWithValue(FakeFlagStorage()),
      authControllerProvider.overrideWith(() => _FakeAuth(auth)),
      routerProvider.overrideWith((ref) => buildAppRouter(ref, routes: _routes)),
      activeOrderCountProvider.overrideWith((ref) async => 0),
      pendingMerchantOrderCountProvider.overrideWith((ref) async => 0),
      updateServiceProvider.overrideWithValue(
        UpdateService(dio: Dio(), versionUrl: '', currentBuild: 1, enabled: false),
      ),
    ],
  );
  addTearDown(container.dispose);
  if (loadGuide) {
    final guide = container.read(guideControllerProvider.notifier);
    await guide.load();
    await guide.markIntroSeen();
  }
  container.read(routerProvider).go(auth.session?.isMerchant == true ? AppRoutes.merchantHome : AppRoutes.discover);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const GunSonuApp()));
  await tester.pump();
  return _App(tester, container, platformCalls);
}

void main() {
  testWidgets('müşteri: Keşfet\'te bir kez; geri tuşu yalnız turu kapatır', (tester) async {
    final app = await _pump(tester, _session(merchant: false));
    expect(app.tourOpen, isFalse); // ilk karede değil, kısa beklemeden sonra
    await app.waitTrigger();

    expect(find.text('Ara ve filtrele'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget); // arama + alt menü Siparişlerim (kart ve konum bu ekranda yok)

    await tester.tap(find.text('İleri'));
    await tester.pumpAndSettle();
    expect(find.text('Siparişlerin ve teslim kodun burada.'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.tourOpen, isFalse);
    expect(app.router.routerDelegate.currentConfiguration.uri.path, AppRoutes.discover);
    expect(app.platformCalls, isNot(contains('SystemNavigator.pop')));
    expect(find.text('Çıkmak için tekrar geri bas'), findsNothing);
    expect(app.guide.coachCustomerSeen, isTrue);

    // Bir daha gösterilmez.
    app.router.go(AppRoutes.showcase);
    await tester.pumpAndSettle();
    app.router.go(AppRoutes.discover);
    await app.waitTrigger();
    expect(app.tourOpen, isFalse);
  });

  testWidgets('rehber yüklenmediyse ve misafire gösterilmez; giriş yapınca gösterilir', (tester) async {
    var app = await _pump(tester, _session(merchant: false), loadGuide: false);
    await app.waitTrigger();
    expect(app.tourOpen, isFalse);

    await tester.pumpWidget(const SizedBox());
    app = await _pump(tester, _guest);
    await app.waitTrigger();
    expect(app.tourOpen, isFalse);

    (app.container.read(authControllerProvider.notifier) as _FakeAuth).set(_session(merchant: false));
    await app.waitTrigger();
    expect(app.tourOpen, isTrue);
  });

  testWidgets('tur açıkken başka ekrana geçilirse ya da oturum kapanırsa tur kalkar', (tester) async {
    final app = await _pump(tester, _session(merchant: false));
    await app.waitTrigger();
    expect(app.tourOpen, isTrue);
    app.router.push('/ilan/1');
    await tester.pumpAndSettle();
    expect(app.tourOpen, isFalse);

    // Başka sekmedeyken başlamaz; Ayarlar'dan sıfırlanıp Keşfet'e dönünce yeniden gösterilir.
    await app.container.read(guideControllerProvider.notifier).reset();
    await app.container.read(guideControllerProvider.notifier).markIntroSeen();
    await app.waitTrigger();
    expect(app.tourOpen, isFalse);
    app.router.pop();
    await app.waitTrigger();
    expect(app.tourOpen, isTrue);

    (app.container.read(authControllerProvider.notifier) as _FakeAuth).set(_guest);
    await tester.pumpAndSettle();
    expect(app.tourOpen, isFalse);
  });

  testWidgets('esnaf: onaylı işletme ana sayfasında İlan oluştur + Teslim et + İşletmem', (tester) async {
    final app = await _pump(tester, _session(merchant: true));
    await app.waitTrigger();
    expect(find.text('İlan oluştur'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);

    await tester.tap(find.text('İleri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İleri'));
    await tester.pumpAndSettle();
    expect(find.text('3/3'), findsOneWidget);
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    expect(app.tourOpen, isFalse);
    expect(app.guide.coachMerchantSeen, isTrue);
    expect(app.guide.coachCustomerSeen, isFalse);
  });
}
