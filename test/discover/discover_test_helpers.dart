import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/features/discover/data/discover_mock_repository.dart';
import 'package:gunsonu/features/discover/presentation/screens/m1_harita_screen.dart';
import 'package:gunsonu/features/discover/presentation/screens/m2_liste_screen.dart';
import 'package:gunsonu/features/discover/presentation/screens/m3_eve_donus_screen.dart';
import 'package:gunsonu/features/discover/providers/discover_providers.dart';
import 'package:gunsonu/features/profile/providers/profile_providers.dart';
import 'package:latlong2/latlong.dart';

const testOrigin = LatLng(41.0040, 28.7270);

final testAddresses = [
  const Address(
    id: 'a1',
    label: LabeledValue('home', 'Ev'),
    title: 'Ev',
    lat: 41.0102,
    lng: 28.7199,
    addressText: 'Denizköşkler Mah. Gümüş Sk. No: 7',
  ),
  const Address(
    id: 'a2',
    label: LabeledValue('work', 'İş'),
    title: 'İş',
    lat: 40.9990,
    lng: 28.7330,
    addressText: 'İAÜ Avcılar Kampüsü, Cihangir Mah.',
  ),
];

/// Keşfet ekranını ağ/konum/karo olmadan açar. Başlangıç yolu: [initial].
/// [deviceOriginOnly] → yalnız cihaz konumu sabitlenir; elle seçilen merkez (konum başlığı) gerçek zincirle çalışır.
Future<void> pumpDiscover(
  WidgetTester tester, {
  required String initial,
  LatLng? origin = testOrigin,
  List<Address>? addresses,
  bool deviceOriginOnly = false,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);

  Widget stub(String name) => Scaffold(body: Center(child: Text(name)));
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.discover,
        builder: (_, _) => const M1HaritaScreen(),
        routes: [
          GoRoute(path: 'liste', builder: (_, _) => const M2ListeScreen()),
          GoRoute(path: 'eve-donus', builder: (_, _) => const M3EveDonusScreen()),
        ],
      ),
      GoRoute(path: '/ilan/:id', builder: (_, s) => stub('ilan ${s.pathParameters['id']}')),
      GoRoute(path: '/isletme/:id', builder: (_, s) => stub('isletme ${s.pathParameters['id']}')),
      GoRoute(path: AppRoutes.locationPermission, builder: (_, _) => stub('O5')),
      GoRoute(path: AppRoutes.addresses, builder: (_, _) => stub('M11.a')),
      GoRoute(path: AppRoutes.addressNew, builder: (_, _) => stub('M11.b')),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        discoverRepositoryProvider.overrideWithValue(MockDiscoverRepository(latency: Duration.zero)),
        discoverMapTilesProvider.overrideWithValue(false),
        if (deviceOriginOnly)
          deviceOriginProvider.overrideWith((ref) async => origin)
        else
          discoverOriginProvider.overrideWith((ref) async => origin),
        addressesProvider.overrideWith((ref) async => addresses ?? testAddresses),
      ],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}
