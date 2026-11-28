import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/api/api_client.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/core/router/app_router.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/core/router/shells.dart';
import 'package:gunsonu/features/auth/data/auth_mock_repository.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';
import 'package:gunsonu/features/guide/guide_controller.dart';
import 'package:gunsonu/features/guide/presentation/guide_intro_screen.dart';
import 'package:gunsonu/features/merchant/providers/merchant_providers.dart';
import 'package:gunsonu/features/orders/data/orders_mock_repository.dart';
import 'package:gunsonu/features/orders/providers/orders_providers.dart';
import 'package:gunsonu/features/profile/data/profile_mock_repository.dart';
import 'package:gunsonu/features/profile/providers/profile_providers.dart';

/// Bellekte token + bayrak deposu (platform kanalı yok).
class _MemoryTokens extends TokenStorage {
  _MemoryTokens({bool prompted = true, bool introSeen = true, String? token})
    : _value = token,
      flags = {'location_prompted': prompted, GuideController.introSeenKey: introSeen};

  /// Kayıtlı olmayan bayrak (ipucu turları) `false`.
  final Map<String, bool> flags;
  String? _value;
  @override
  String? get token => _value;
  @override
  Future<String?> read() async => _value;
  @override
  Future<void> save(String token) async => _value = token;
  @override
  Future<void> clear() async => _value = null;
  @override
  Future<bool> readFlag(String key) async => flags[key] ?? false;
  @override
  Future<void> writeFlag(String key, bool value) async => flags[key] = value;
}

class _CountingOrders extends MockOrdersRepository {
  _CountingOrders() : super(latency: Duration.zero);
  int calls = 0;
  @override
  Future<Paginated<CustomerOrder>> myOrders({required bool active, int page = 1}) {
    calls++;
    return super.myOrders(active: active, page: page);
  }
}

class _CountingProfile extends MockProfileRepository {
  _CountingProfile() : super(delay: Duration.zero);
  int calls = 0;
  @override
  Future<List<Address>> addresses() {
    calls++;
    return super.addresses();
  }
}

GoRoute _page(String path, {List<RouteBase> routes = const []}) => GoRoute(
  path: path,
  builder: (_, s) => Scaffold(body: Center(child: Text('ekran:${s.uri}'))),
  routes: routes,
);

StatefulShellBranch _branch(String path, {List<RouteBase> routes = const []}) =>
    StatefulShellBranch(routes: [_page(path, routes: routes)]);

/// Gerçek yönlendirme + oturum dinleyicisi + gerçek alt menü; ekranlar yer tutucu (rota ağacı app_router ile aynı şekilde).
final _routes = <RouteBase>[
  _page(AppRoutes.splash),
  _page(AppRoutes.login),
  _page(AppRoutes.register),
  _page(AppRoutes.verifyEmail),
  _page(AppRoutes.locationPermission),
  _page(AppRoutes.suspended),
  GoRoute(path: AppRoutes.intro, builder: (_, _) => const GuideIntroRoute()),
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => CustomerShell(navigationShell: shell),
    branches: [
      _branch(AppRoutes.discover, routes: [_page('liste')]),
      _branch(AppRoutes.showcase),
      _branch(AppRoutes.orders),
      _branch(AppRoutes.profile),
    ],
  ),
  _page('/ilan/:id'),
  _page('/odeme/:id'),
  _page(AppRoutes.settings),
  StatefulShellRoute.indexedStack(
    builder: (_, _, shell) => MerchantShell(navigationShell: shell),
    branches: [
      _branch(AppRoutes.merchantHome),
      _branch(AppRoutes.merchantOrders),
      _branch(AppRoutes.merchantDeliver),
      _branch(AppRoutes.merchantAnalytics),
      _branch(AppRoutes.merchantBusiness),
    ],
  ),
];

class _App {
  _App(this.tester, this.container, this.router, this.orders);
  final WidgetTester tester;
  final ProviderContainer container;
  final GoRouter router;
  final _CountingOrders orders;

  AuthController get auth => container.read(authControllerProvider.notifier);

  /// Yığının en üstündeki ekran.
  String get top => tester.widget<Text>(find.textContaining('ekran:').hitTestable()).data!.substring(6);

  Future<void> login(String email) => settle(auth.login(email: email, password: '12345678'));

  /// Sahte saatte [work]'ün zamanlayıcılarını ilerletir, sonra geçişlerin bitmesini bekler.
  Future<void> settle(Future<void> work) async {
    work.ignore();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }
}

Future<_App> _pump(WidgetTester tester, {bool prompted = true, bool introSeen = true, String? token}) async {
  MockAuthRepository.reset();
  final storage = _MemoryTokens(prompted: prompted, introSeen: introSeen, token: token);
  final orders = _CountingOrders();
  final container = ProviderContainer(
    overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(MockAuthRepository(storage, latency: Duration.zero)),
      splashMinDurationProvider.overrideWithValue(Duration.zero),
      ordersRepositoryProvider.overrideWithValue(orders),
      pendingMerchantOrderCountProvider.overrideWith((ref) async => 0),
      routerProvider.overrideWith((ref) => buildAppRouter(ref, routes: _routes)),
    ],
  );
  addTearDown(container.dispose);
  final router = container.read(routerProvider);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  final app = _App(tester, container, router, orders);
  await app.settle(app.auth.bootstrap());
  return app;
}

void main() {
  testWidgets('açılış: oturum yokken giriş ekranı değil Keşfet; aktif sipariş rozeti istek atmaz', (tester) async {
    final app = await _pump(tester);
    expect(app.top, AppRoutes.discover);
    expect(app.orders.calls, 0);
  });

  testWidgets('ilk açılışta konum izni (O5) bir kez gösterilir', (tester) async {
    final app = await _pump(tester, prompted: false);
    expect(app.top, AppRoutes.locationPermission);

    await app.settle(app.auth.markLocationPrompted());
    app.router.go(AppRoutes.discover);
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.discover);

    // Sonraki açılış: doğrudan Keşfet.
    app.router.go(AppRoutes.splash);
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.discover);
  });

  testWidgets('ilk açılış: misafir önce tanıtımı görür; Atla → O5 → Keşfet, bir daha gösterilmez', (tester) async {
    final app = await _pump(tester, prompted: false, introSeen: false);
    expect(find.byType(GuideIntroScreen), findsOneWidget);

    // Tanıtım bitmeden başka yere gidilemez.
    app.router.go(AppRoutes.discover);
    await tester.pumpAndSettle();
    expect(find.byType(GuideIntroScreen), findsOneWidget);

    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();
    expect(find.byType(GuideIntroScreen), findsNothing);
    expect(app.top, AppRoutes.locationPermission);
    expect(await app.container.read(tokenStorageProvider).readFlag(GuideController.introSeenKey), isTrue);

    await app.settle(app.auth.markLocationPrompted());
    app.router.go(AppRoutes.splash);
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.discover);
    app.router.go(AppRoutes.intro);
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.discover);
  });

  testWidgets('oturumu açık gelen kullanıcı tanıtımı görmez (çıkıştan sonra da)', (tester) async {
    final app = await _pump(tester, introSeen: false, token: 'mock:musteri@gunsonu.test');
    expect(app.auth.state.isAuthenticated, isTrue);
    expect(app.top, AppRoutes.discover);

    await app.settle(app.auth.logout());
    expect(find.byType(GuideIntroScreen), findsNothing);
    expect(app.top, AppRoutes.discover);
  });

  testWidgets('Ayarlar → tanıtımı tekrar aç: oturumluya açılır, bitince Ayarlar\'a döner', (tester) async {
    final app = await _pump(tester);
    await app.login('musteri@gunsonu.test');
    app.router.push(AppRoutes.settings);
    await tester.pumpAndSettle();

    final guide = app.container.read(guideControllerProvider.notifier);
    await guide.reset();
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.settings); // sıfırlama oturumluyu tanıtıma zorlamaz

    app.router.push(AppRoutes.introReplay);
    await tester.pumpAndSettle();
    expect(find.byType(GuideIntroScreen), findsOneWidget);

    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();
    expect(find.byType(GuideIntroScreen), findsNothing);
    expect(app.top, AppRoutes.settings);
    final state = app.container.read(guideControllerProvider);
    expect(state.introSeen, isTrue);
    expect(state.shouldShowCoach(GuideRole.customer), isTrue);
  });

  testWidgets('Satın al: giriş ekranı ilanın üstüne açılır, geri ilana döner', (tester) async {
    final app = await _pump(tester);
    app.router.push(AppRoutes.listing('5'));
    await tester.pumpAndSettle();
    app.router.push(AppRoutes.checkout('5'));
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.login);
    expect(app.auth.returnTo, AppRoutes.checkout('5'));

    app.router.pop();
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.listing('5'));
  });

  testWidgets('girişten sonra kaldığı eyleme (ödeme) döner; hedef tüketilir', (tester) async {
    final app = await _pump(tester);
    app.router.push(AppRoutes.listing('5'));
    await tester.pumpAndSettle();
    app.router.push(AppRoutes.checkout('5'));
    await tester.pumpAndSettle();

    await app.login('musteri@gunsonu.test');
    expect(app.top, AppRoutes.checkout('5'));
    expect(app.auth.returnTo, isNull);
  });

  testWidgets('kayıt + e-posta doğrulama (O3 → O4) bitince de hedefe döner', (tester) async {
    final app = await _pump(tester);
    app.router.push(AppRoutes.checkout('5'));
    await tester.pumpAndSettle();
    app.router.push(AppRoutes.register);
    await tester.pumpAndSettle();
    app.router.push(AppRoutes.verifyEmailFor('dogrulanmamis@gunsonu.test'));
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.verifyEmailFor('dogrulanmamis@gunsonu.test'));
    expect(app.auth.returnTo, AppRoutes.checkout('5'));

    await app.settle(app.auth.verifyEmail(email: 'dogrulanmamis@gunsonu.test', code: MockAuthRepository.mockCode));
    expect(app.top, AppRoutes.checkout('5'));
  });

  testWidgets('alt menü: misafir Siparişlerim\'e dokununca giriş açılır, girişten sonra o sekme', (tester) async {
    final app = await _pump(tester);
    await tester.tap(find.text('Siparişlerim'));
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.login);
    expect(app.router.canPop(), isTrue);

    await app.login('musteri@gunsonu.test');
    expect(app.top, AppRoutes.orders);
    expect(app.orders.calls, 1); // rozet artık çekildi
  });

  testWidgets('alt menü: misafir Profil → giriş; vazgeçip Vitrin\'e geçerse hedef silinir', (tester) async {
    final app = await _pump(tester);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.login);
    expect(app.auth.returnTo, AppRoutes.profile);

    app.router.pop();
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.discover);
    await tester.tap(find.text('Vitrin'));
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.showcase);
    expect(app.auth.returnTo, isNull);
  });

  testWidgets('esnaf girişinde hedef atılır, esnaf ana sayfası açılır', (tester) async {
    final app = await _pump(tester);
    app.router.push(AppRoutes.checkout('5'));
    await tester.pumpAndSettle();

    await app.login('esnaf@gunsonu.test');
    expect(app.top, AppRoutes.merchantHome);
    expect(app.auth.returnTo, isNull);
  });

  testWidgets('askıdaki hesap O6\'ya gider (misafir kapısı bozmaz)', (tester) async {
    final app = await _pump(tester);
    app.router.push(AppRoutes.checkout('5'));
    await tester.pumpAndSettle();
    await app.login('askida@gunsonu.test');
    expect(app.top, AppRoutes.suspended);
  });

  testWidgets('çıkış → misafir Keşfet (giriş ekranı değil)', (tester) async {
    final app = await _pump(tester);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await app.login('musteri@gunsonu.test');
    expect(app.top, AppRoutes.profile);
    app.router.push(AppRoutes.settings);
    await tester.pumpAndSettle();

    await app.settle(app.auth.logout());
    expect(app.top, AppRoutes.discover);
    expect(app.auth.returnTo, isNull);
    expect(app.container.read(authControllerProvider).status, AuthStatus.unauthenticated);
  });

  testWidgets('oturum süresi doldu (401) → misafir Keşfet', (tester) async {
    final app = await _pump(tester);
    await tester.tap(find.text('Siparişlerim'));
    await tester.pumpAndSettle();
    await app.login('musteri@gunsonu.test');
    expect(app.top, AppRoutes.orders);

    app.auth.handleUnauthorized();
    await tester.pumpAndSettle();
    expect(app.top, AppRoutes.discover);
  });

  test('misafirde kayıtlı adres ve aktif sipariş sayısı için istek atılmaz', () async {
    final orders = _CountingOrders();
    final profile = _CountingProfile();
    final c = ProviderContainer(
      overrides: [
        ordersRepositoryProvider.overrideWithValue(orders),
        profileRepositoryProvider.overrideWithValue(profile),
      ],
    );
    addTearDown(c.dispose);
    c.listen(addressesProvider, (_, _) {});
    c.listen(activeOrderCountProvider, (_, _) {});
    expect(await c.read(addressesProvider.future), isEmpty);
    expect(await c.read(activeOrderCountProvider.future), 0);
    expect(orders.calls, 0);
    expect(profile.calls, 0);
  });
}
