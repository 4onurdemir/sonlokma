import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/mock/mock_data.dart';
import 'package:gunsonu/core/models/domain.dart' show BusinessRules;
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/core/theme/app_theme.dart';
import 'package:gunsonu/core/widgets/app_snackbar.dart';
import 'package:gunsonu/features/discover/providers/discover_providers.dart'
    show businessRulesProvider, categoriesProvider;
import 'package:gunsonu/features/merchant/data/merchant_mock_repository.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e1_isletme_kaydi_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e1a_sube_form_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e2_onay_bekleniyor_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e3_ana_sayfa_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e3a_ilanlarim_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e4_ilan_form_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e4a_onizleme_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e5_teslim_et_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e5b_teslim_tamam_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e6_siparisler_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e6a_siparis_detay_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e7_musteriyi_puanla_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e9_isletmem_screen.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e9a_isletme_duzenle_screen.dart';
import 'package:gunsonu/features/merchant/providers/merchant_providers.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Kamera/galeri yerine sabit yol döndürür (dosya yok → görsel yer tutucuya düşer).
class FakePhotoPicker extends PhotoPicker {
  const FakePhotoPicker();
  @override
  Future<String?> pick(ImageSource source) async => '/tmp/gunsonu-test-photo.jpg';
}

Future<void> merchantTestSetUp() async {
  await initializeDateFormatting('tr_TR');
  MockMerchantRepository.reset();
}

/// Esnaf ekranlarını mock repository + kamera/harita/görsel seçici kapalı olarak açar.
Future<void> pumpMerchant(
  WidgetTester tester,
  String location, {
  List<Override> overrides = const [],
  List<RouteBase> extraRoutes = const [],
}) async {
  tester.view.physicalSize = const Size(1650, 3300);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: location,
    routes: [
      ...extraRoutes,
      GoRoute(path: AppRoutes.merchantRegister, builder: (_, _) => const E1IsletmeKaydiScreen()),
      GoRoute(
        path: AppRoutes.merchantBranchNew,
        builder: (_, s) => E1aSubeFormScreen(live: s.extra == true),
      ),
      GoRoute(
        path: '/esnaf/sube/:id/duzenle',
        builder: (_, s) => E1aSubeFormScreen(branchId: s.pathParameters['id'], live: s.extra == true),
      ),
      GoRoute(path: AppRoutes.merchantPending, builder: (_, _) => const E2OnayBekleniyorScreen()),
      GoRoute(
        path: AppRoutes.merchantHome,
        builder: (_, _) => const E3AnaSayfaScreen(),
        routes: [GoRoute(path: 'ilanlarim', builder: (_, _) => const E3aIlanlarimScreen())],
      ),
      GoRoute(path: AppRoutes.merchantOrders, builder: (_, _) => const E6SiparislerScreen()),
      GoRoute(path: AppRoutes.merchantDeliver, builder: (_, _) => const E5TeslimEtScreen()),
      GoRoute(path: AppRoutes.merchantAnalytics, builder: (_, _) => const Scaffold()),
      GoRoute(path: AppRoutes.merchantBusiness, builder: (_, _) => const E9IsletmemScreen()),
      GoRoute(path: AppRoutes.merchantBusinessEdit, builder: (_, _) => const E9aIsletmeDuzenleScreen()),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const Scaffold(body: Text('AYARLAR')),
      ),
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
            builder: (_, s) => E7MusteriyiPuanlaScreen(orderId: s.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/esnaf/teslim/:id/tamam',
        builder: (_, s) => E5bTeslimTamamScreen(orderId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/isletme/:id',
        builder: (_, _) => const Scaffold(body: Text('M5')),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const Scaffold(body: Text('O2')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        merchantRepositoryProvider.overrideWithValue(MockMerchantRepository(latency: Duration.zero)),
        qrScannerEnabledProvider.overrideWithValue(false),
        mapTilesEnabledProvider.overrideWithValue(false),
        photoPickerProvider.overrideWithValue(const FakePhotoPicker()),
        categoriesProvider.overrideWith((ref) => MockData.categories),
        businessRulesProvider.overrideWith(
          (ref) => const BusinessRules(commissionRate: 12, cancelWindowMinutes: 60, maxPickupHours: 3),
        ),
        ...overrides,
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        scaffoldMessengerKey: rootMessengerKey,
        locale: const Locale('tr', 'TR'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Ekranı parametreleriyle `/t` rotasında açar (diğer esnaf rotaları da tanımlı).
Future<void> pumpMerchantScreen(WidgetTester tester, Widget screen, {List<Override> overrides = const []}) =>
    pumpMerchant(
      tester,
      '/t',
      overrides: overrides,
      extraRoutes: [GoRoute(path: '/t', builder: (_, _) => screen)],
    );
