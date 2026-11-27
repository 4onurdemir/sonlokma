import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/app.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/core/router/app_router.dart';
import 'package:gunsonu/core/router/auth_redirect.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/core/router/shells.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';
import 'package:gunsonu/features/merchant/providers/merchant_providers.dart';
import 'package:gunsonu/features/orders/providers/orders_providers.dart';
import 'package:gunsonu/features/update/update_service.dart';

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

class _FakeAuth extends AuthController {
  _FakeAuth(this._initial);
  final AuthState _initial;
  @override
  AuthState build() => _initial;
}

/// Ekran yerine yol adını yazan sayfa: geri sonrası hangi ekranda olduğumuz metinden okunur.
GoRoute _page(String path, {List<RouteBase> routes = const []}) => GoRoute(
  path: path,
  builder: (_, s) => Scaffold(body: Center(child: Text('ekran:${s.matchedLocation}'))),
  routes: routes,
);

StatefulShellBranch _branch(String path, {List<RouteBase> routes = const []}) =>
    StatefulShellBranch(routes: [_page(path, routes: routes)]);

/// Gerçek uygulama kabuğu (GunSonuApp + gerçek shell'ler + gerçek yönlendirme), ekranlar yer tutucu.
/// Rota ağacı app_router.dart ile aynı şekilde: sekmeler shell içinde, tam ekranlar kökte.
Future<List<String>> _pumpApp(
  WidgetTester tester, {
  required bool merchant,
  required String location,
  UpdateService? updates,
}) async {
  final platformCalls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    platformCalls.add(call.method);
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

  final auth = _session(merchant: merchant);
  final router = GoRouter(
    initialLocation: location,
    redirect: (_, state) => authRedirect(auth, state),
    routes: [
      _page(AppRoutes.login),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => CustomerShell(navigationShell: shell),
        branches: [
          _branch(AppRoutes.discover, routes: [_page('liste')]),
          _branch(AppRoutes.showcase),
          _branch(AppRoutes.orders),
          _branch(AppRoutes.profile, routes: [_page('adreslerim')]),
        ],
      ),
      _page('/ilan/:id'),
      _page(AppRoutes.myAnalytics),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MerchantShell(navigationShell: shell),
        branches: [
          _branch(AppRoutes.merchantHome, routes: [_page('ilanlarim')]),
          _branch(AppRoutes.merchantOrders),
          _branch(AppRoutes.merchantDeliver),
          _branch(AppRoutes.merchantAnalytics),
          _branch(AppRoutes.merchantBusiness),
        ],
      ),
      _page(AppRoutes.merchantListingNew),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        routerProvider.overrideWithValue(router),
        authControllerProvider.overrideWith(() => _FakeAuth(auth)),
        activeOrderCountProvider.overrideWith((ref) async => 0),
        pendingMerchantOrderCountProvider.overrideWith((ref) async => 0),
        updateServiceProvider.overrideWithValue(
          updates ?? UpdateService(dio: Dio(), versionUrl: '', currentBuild: 1, enabled: false),
        ),
      ],
      child: const GunSonuApp(),
    ),
  );
  await tester.pumpAndSettle();
  return platformCalls;
}

/// Zorunlu güncelleme bekleyen sahte servis (ağa çıkmaz).
class _MandatoryUpdate extends UpdateService {
  _MandatoryUpdate() : super(dio: Dio(), versionUrl: '', currentBuild: 1);

  @override
  Future<UpdateInfo?> check() async => UpdateInfo(
    versionCode: 9,
    versionName: '9.0.0',
    minVersionCode: 9,
    apkUrl: Uri.parse('https://sondilim.com/downloads/x.apk'),
    notes: '',
  );
}

/// Sistem geri tuşu / kenardan geri hareketi.
Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

bool _exited(List<String> calls) => calls.contains('SystemNavigator.pop');

void main() {
  const exitHint = 'Çıkmak için tekrar geri bas';

  testWidgets('müşteri: Profil sekmesinin kökünde geri → Keşfet sekmesi (uygulama kapanmaz)', (tester) async {
    final calls = await _pumpApp(tester, merchant: false, location: AppRoutes.profile);
    expect(find.text('ekran:/profil'), findsOneWidget);

    await _back(tester);
    expect(find.text('ekran:/kesfet'), findsOneWidget);
    expect(find.text(exitHint), findsNothing);
    expect(_exited(calls), isFalse);
  });

  testWidgets('Keşfet kökünde ilk geri uyarı gösterir, ikinci geri uygulamadan çıkar', (tester) async {
    final calls = await _pumpApp(tester, merchant: false, location: AppRoutes.discover);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(exitHint), findsOneWidget);
    expect(find.text('ekran:/kesfet'), findsOneWidget);
    expect(_exited(calls), isFalse);

    await tester.binding.handlePopRoute();
    expect(_exited(calls), isTrue);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('sekme içi alt rota: /profil/adreslerim → Profil kökü → Keşfet', (tester) async {
    final calls = await _pumpApp(tester, merchant: false, location: AppRoutes.addresses);
    expect(find.text('ekran:/profil/adreslerim'), findsOneWidget);

    await _back(tester);
    expect(find.text('ekran:/profil'), findsOneWidget);
    expect(find.text('ekran:/profil/adreslerim'), findsNothing);

    await _back(tester);
    expect(find.text('ekran:/kesfet'), findsOneWidget);
    expect(_exited(calls), isFalse);
  });

  testWidgets('esnaf: İşletmem sekmesinde geri → Ana sayfa; orada ilk geri uyarı', (tester) async {
    final calls = await _pumpApp(tester, merchant: true, location: AppRoutes.merchantBusiness);
    expect(find.text('ekran:/esnaf/isletmem'), findsOneWidget);

    await _back(tester);
    expect(find.text('ekran:/esnaf/ana-sayfa'), findsOneWidget);
    expect(find.text(exitHint), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(exitHint), findsOneWidget);
    expect(_exited(calls), isFalse);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('yığını boş tam ekran (doğrudan go): geri → rolün ana ekranı', (tester) async {
    final calls = await _pumpApp(tester, merchant: false, location: AppRoutes.myAnalytics);
    expect(find.text('ekran:/analitigim'), findsOneWidget);
    await _back(tester);
    expect(find.text('ekran:/kesfet'), findsOneWidget);
    expect(_exited(calls), isFalse);

    final merchantCalls = await _pumpApp(tester, merchant: true, location: AppRoutes.merchantListingNew);
    expect(find.text('ekran:/esnaf/ilan/yeni'), findsOneWidget);
    await _back(tester);
    expect(find.text('ekran:/esnaf/ana-sayfa'), findsOneWidget);
    expect(_exited(merchantCalls), isFalse);
  });

  testWidgets('push edilmiş detay ve açık sheet: geri yalnız onu kapatır', (tester) async {
    final calls = await _pumpApp(tester, merchant: false, location: AppRoutes.profile);
    final context = tester.element(find.text('ekran:/profil'));

    GoRouter.of(context).push(AppRoutes.listing('7'));
    await tester.pumpAndSettle();
    expect(find.text('ekran:/ilan/7'), findsOneWidget);
    await _back(tester);
    expect(find.text('ekran:/ilan/7'), findsNothing);
    expect(find.text('ekran:/profil'), findsOneWidget);

    showModalBottomSheet<void>(
      context: context,
      builder: (_) => const SizedBox(height: 200, child: Text('sheet')),
    );
    await tester.pumpAndSettle();
    expect(find.text('sheet'), findsOneWidget);
    await _back(tester);
    expect(find.text('sheet'), findsNothing);
    expect(find.text('ekran:/profil'), findsOneWidget);
    expect(_exited(calls), isFalse);
  });

  testWidgets('zorunlu güncelleme diyaloğu açıkken geri yutulur: sekme değişmez, uygulama kapanmaz', (tester) async {
    final calls = await _pumpApp(tester, merchant: false, location: AppRoutes.profile, updates: _MandatoryUpdate());
    expect(find.text('Yeni sürüm var'), findsOneWidget);

    await _back(tester);
    expect(find.text('Yeni sürüm var'), findsOneWidget);
    expect(find.text('ekran:/profil'), findsOneWidget);
    expect(_exited(calls), isFalse);
  });

  testWidgets('predictive back: çerçeve her zaman geriyi üstlenir (kökte de)', (tester) async {
    final frameworkHandlesBack = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') frameworkHandlesBack.add(call.arguments);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    final auth = _session(merchant: false);
    final router = GoRouter(initialLocation: AppRoutes.discover, routes: [_page(AppRoutes.discover)]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          routerProvider.overrideWithValue(router),
          authControllerProvider.overrideWith(() => _FakeAuth(auth)),
          updateServiceProvider.overrideWithValue(
            UpdateService(dio: Dio(), versionUrl: '', currentBuild: 1, enabled: false),
          ),
        ],
        child: const GunSonuApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(frameworkHandlesBack, isNotEmpty);
    expect(frameworkHandlesBack, everyElement(isTrue));
  });
}
