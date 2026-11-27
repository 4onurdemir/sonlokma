import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/models/domain.dart' show BusinessRules;
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/core/utils/location_service.dart';
import 'package:gunsonu/core/widgets/app_snackbar.dart';
import 'package:gunsonu/features/discover/providers/discover_providers.dart' show businessRulesProvider;
import 'package:gunsonu/features/listing/data/listing_mock_repository.dart';
import 'package:gunsonu/features/listing/providers/listing_providers.dart';
import 'package:gunsonu/features/orders/data/orders_mock_repository.dart';
import 'package:gunsonu/features/orders/providers/orders_providers.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Konum servisi sahtesi (testte geolocator çağrısı yok).
class FakeLocationService extends LocationService {
  FakeLocationService({this.access = LocationAccess.granted, this.lat, this.lng});
  LocationAccess access;
  double? lat;
  double? lng;

  @override
  Future<LocationAccess> status() async => access;
  @override
  Future<LocationAccess> request() async => access;
  @override
  Future<bool> openAppSettings() async => true;
  @override
  Future<bool> openLocationSettings() async => true;
  @override
  Future<Position?> current() async => lat == null
      ? null
      : Position(
          latitude: lat!,
          longitude: lng!,
          timestamp: DateTime.now(),
          accuracy: 5,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
}

/// Bugün saat [h]:[m] (mock teslim aralıkları bugüne göre).
DateTime todayAt(int h, [int m = 0]) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day, h, m);
}

/// Ekranı gerçek GoRouter + mock repository'lerle açar. Tanımsız rotaya gidilirse `nav:<yol>` metni görünür.
Future<({MockOrdersRepository orders})> pumpScreen(
  WidgetTester tester, {
  required String path,
  required Widget Function(GoRouterState state) builder,
  String? initialLocation,
  MockOrdersRepository? orders,
  LocationService? location,
  BusinessRules rules = const BusinessRules(commissionRate: 12, cancelWindowMinutes: 60, maxPickupHours: 3),
  List<Override> overrides = const [],
  List<String> stubPaths = const [],
}) async {
  await initializeDateFormatting('tr_TR');
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final repo = orders ?? MockOrdersRepository(latency: Duration.zero, clock: () => todayAt(18));
  final router = GoRouter(
    initialLocation: initialLocation ?? path,
    routes: [
      GoRoute(path: path, builder: (_, s) => builder(s)),
      // Yığın davranışı (go + push, geri) sınanacaksa hedefler gerçek rota olmalı.
      for (final p in stubPaths)
        GoRoute(
          path: p,
          builder: (_, s) => Scaffold(body: Text('nav:${s.uri}')),
        ),
    ],
    errorBuilder: (_, s) => Scaffold(body: Text('nav:${s.uri}')),
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ordersRepositoryProvider.overrideWithValue(repo),
        listingRepositoryProvider.overrideWithValue(MockListingRepository(latency: Duration.zero)),
        currentPositionProvider.overrideWith((ref) async => null),
        businessRulesProvider.overrideWith((ref) => rules),
        locationServiceProvider.overrideWithValue(location ?? FakeLocationService()),
        ...overrides,
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        scaffoldMessengerKey: rootMessengerKey,
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    ),
  );
  await settle(tester);
  return (orders: repo);
}

/// Tekrarlayan iskelet animasyonu yüzünden pumpAndSettle yerine birkaç kare.
Future<void> settle(WidgetTester tester, [int frames = 6]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
