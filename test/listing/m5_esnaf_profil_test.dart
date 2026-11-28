import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/mock/mock_data.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';
import 'package:gunsonu/features/listing/presentation/screens/m5_esnaf_profil_screen.dart';

import 'package:gunsonu/features/listing/providers/listing_providers.dart';

import '../orders/test_harness.dart';

const _session = AppSession(
  user: AppUser(id: '1', name: 'Elif Yıldız', email: 'elif.yildiz@gmail.com', emailVerified: true),
  profile: AppProfile(role: LabeledValue('customer', 'Müşteri'), status: LabeledValue('active', 'Aktif')),
);

void main() {
  testWidgets('M5 hata durumunda da geri butonu var', (tester) async {
    await pumpScreen(
      tester,
      path: '/isletme/:id',
      initialLocation: '/isletme/${MockIds.business}',
      builder: (s) => M5EsnafProfilScreen(businessId: s.pathParameters['id']!),
      overrides: [businessProfileProvider(MockIds.business).overrideWithValue(const AsyncError('x', StackTrace.empty))],
    );
    expect(find.text('Tekrar dene'), findsOneWidget);
    await tester.tap(find.byTooltip('Geri'));
    await settle(tester);
    expect(find.text('nav:/kesfet'), findsOneWidget);
  });

  testWidgets('M5 açılır; Geçmişte sattıkları sekmesi', (tester) async {
    await pumpScreen(
      tester,
      path: '/isletme/:id',
      initialLocation: '/isletme/${MockIds.business}',
      builder: (s) => M5EsnafProfilScreen(businessId: s.pathParameters['id']!),
    );
    expect(find.text('Lale Pastanesi'), findsOneWidget);
    expect(find.text('Onaylı işletme'), findsOneWidget);
    // Açıklama ve şubenin çalışma saatleri (varsa) görünür.
    expect(find.text(MockData.lale.description!), findsOneWidget);
    expect(find.text(MockData.laleBranch.workingHours!), findsOneWidget);
    expect(find.text('124 kg'), findsOneWidget);
    expect(find.text('Ara'), findsOneWidget);

    // Açıklama ve çalışma saati üst bölümü uzattı; ilan ızgarası (tembel) kaydırınca kurulur.
    await tester.drag(find.text('124 kg'), const Offset(0, -400));
    await settle(tester);
    expect(find.text('Çikolatalı yaş pasta (8 kişilik)'), findsOneWidget);
    await tester.tap(find.text('Geçmişte sattıkları'));
    await settle(tester);
    expect(find.text('Tereyağlı kurabiye (500 g)'), findsOneWidget);
  });

  testWidgets('M5 ⋯ → Esnafı raporla sheet', (tester) async {
    await pumpScreen(
      tester,
      path: '/isletme/:id',
      initialLocation: '/isletme/${MockIds.business}',
      builder: (s) => M5EsnafProfilScreen(businessId: s.pathParameters['id']!),
      overrides: [sessionProvider.overrideWithValue(_session)],
    );
    await tester.tap(find.byType(PopupMenuButton<String>));
    await settle(tester);
    await tester.tap(find.text('Esnafı raporla'));
    await settle(tester);
    expect(find.text('Teslim etmedi / QR okutmadı'), findsOneWidget);
  });

  testWidgets('M5 misafir: Esnafı raporla giriş ekranını açar, girişten sonra bu profile dönülür', (tester) async {
    await pumpScreen(
      tester,
      path: '/isletme/:id',
      initialLocation: '/isletme/${MockIds.business}',
      builder: (s) => M5EsnafProfilScreen(businessId: s.pathParameters['id']!),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(M5EsnafProfilScreen)));
    await tester.tap(find.byType(PopupMenuButton<String>));
    await settle(tester);
    await tester.tap(find.text('Esnafı raporla'));
    await settle(tester);
    expect(find.text('Teslim etmedi / QR okutmadı'), findsNothing);
    expect(find.text('nav:/giris'), findsOneWidget);
    expect(container.read(authControllerProvider.notifier).returnTo, '/isletme/${MockIds.business}');
  });
}
