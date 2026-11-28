import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';
import 'package:gunsonu/features/orders/providers/orders_providers.dart' show ordersTabProvider;
import 'package:gunsonu/features/profile/data/profile_mock_repository.dart';
import 'package:gunsonu/features/profile/presentation/screens/m11_profil_screen.dart';
import 'package:gunsonu/features/profile/providers/profile_providers.dart';

import 'profile_test_harness.dart';

const _session = AppSession(
  user: AppUser(id: '1', name: 'Elif Yıldız', email: 'elif.yildiz@gmail.com', emailVerified: true),
  profile: AppProfile(role: LabeledValue('customer', 'Müşteri'), status: LabeledValue('active', 'Aktif')),
);

class _EmptySavingsRepo extends MockProfileRepository {
  _EmptySavingsRepo() : super(delay: Duration.zero);
  @override
  Future<Savings> savings() async => const Savings(month: SavingsTotals(), allTime: SavingsTotals());
}

void main() {
  final overrides = [
    sessionProvider.overrideWithValue(_session),
    profileRepositoryProvider.overrideWithValue(MockProfileRepository(delay: Duration.zero)),
  ];

  testWidgets('M11 açılır: ad, tasarruf sayacı, menü', (tester) async {
    await pumpScreen(tester, const M11ProfilScreen(), overrides: overrides);
    expect(find.text('Elif Yıldız'), findsOneWidget);
    expect(find.text('elif.yildiz@gmail.com'), findsOneWidget);
    expect(find.text('740 TL'), findsOneWidget);
    expect(find.text('plastik kap'), findsOneWidget);
    expect(find.text('Analitiğim'), findsOneWidget);
    expect(find.text('Adreslerim'), findsOneWidget);
    expect(find.text('Çıkış yap'), findsOneWidget);
  });

  testWidgets('M11 hiç adres yokken Adreslerim alt yazısı "Adres ekle"', (tester) async {
    await pumpScreen(
      tester,
      const M11ProfilScreen(),
      overrides: [...overrides, addressesProvider.overrideWith((ref) async => const <Address>[])],
    );
    expect(find.text('Adres ekle'), findsOneWidget);
    expect(find.text('Ev, İş'), findsNothing);
  });

  testWidgets('M11 "Tüm zamanlar" sekmesi toplamı değiştirir', (tester) async {
    await pumpScreen(tester, const M11ProfilScreen(), overrides: overrides);
    await tester.tap(find.text('Tüm zamanlar'));
    await tester.pumpAndSettle();
    expect(find.text('2.000 TL'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
  });

  testWidgets('M11 çıkış onay dialogu açılır, Vazgeç kapatır', (tester) async {
    await pumpScreen(tester, const M11ProfilScreen(), overrides: overrides);
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(find.text('Çıkış yapmak istiyor musun?'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('Çıkış yapmak istiyor musun?'), findsNothing);
  });

  testWidgets('M11 siparişsiz kullanıcıda boş sayaç', (tester) async {
    await pumpScreen(
      tester,
      const M11ProfilScreen(),
      overrides: [
        sessionProvider.overrideWithValue(_session),
        profileRepositoryProvider.overrideWithValue(_EmptySavingsRepo()),
      ],
    );
    expect(find.text('Henüz yemek kurtarmadın. İlk siparişinle sayaç başlar.'), findsOneWidget);
    expect(find.text('Yemek keşfet'), findsOneWidget);
  });

  testWidgets('M11 Analitiğim satırı M11.c rotasına gider', (tester) async {
    await pumpScreen(tester, const M11ProfilScreen(), overrides: overrides);
    await tester.tap(find.text('Analitiğim'));
    await tester.pumpAndSettle();
    expect(find.text('ROUTE /analitigim'), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets);
  });

  testWidgets('M11 "Sipariş geçmişi" Siparişlerim\'in Geçmiş sekmesini açar', (tester) async {
    await pumpScreen(tester, const M11ProfilScreen(), overrides: overrides);
    final container = ProviderScope.containerOf(tester.element(find.byType(M11ProfilScreen)));
    expect(container.read(ordersTabProvider), 0);
    await tester.ensureVisible(find.text('Sipariş geçmişi'));
    await tester.tap(find.text('Sipariş geçmişi'));
    await tester.pumpAndSettle();
    expect(container.read(ordersTabProvider), 1);
    expect(find.text('ROUTE /siparislerim'), findsOneWidget);
  });
}
