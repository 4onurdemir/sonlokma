import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/mock/mock_data.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/features/merchant/data/merchant_mock_repository.dart';
import 'package:gunsonu/features/merchant/data/merchant_repository.dart';

import 'merchant_test_helpers.dart';

String _fieldText(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(find.descendant(of: field, matching: find.byType(EditableText))).controller.text;

Future<void> _openBranchSheet(WidgetTester tester) async {
  await tester.tap(find.text('Şubeler'));
  await tester.pumpAndSettle();
}

Future<void> _openBranchEdit(WidgetTester tester, String branchId) async {
  await _openBranchSheet(tester);
  await tester.ensureVisible(find.byKey(ValueKey('edit-branch-$branchId')));
  await tester.tap(find.byKey(ValueKey('edit-branch-$branchId')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(merchantTestSetUp);

  final repo = MockMerchantRepository(latency: Duration.zero);
  // Mock gecikmesi gerçek zamanlayıcı: sahte saat altında `runAsync` dışında tamamlanmaz.
  Future<OwnBusiness> business(WidgetTester tester) async => (await tester.runAsync(repo.business))!;

  testWidgets('E9 → İşletme bilgileri: ad + açıklama kaydedilir, E9 ve önizleme yeni değeri gösterir', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantBusiness);
    await tester.tap(find.text('İşletme bilgileri'));
    await tester.pumpAndSettle();

    // Form mevcut değerlerle açılır; kilitli alanlar (unvan/VKN/IBAN) formda yok.
    expect(_fieldText(tester, find.byKey(const ValueKey('display-name'))), 'Lale Pastanesi');
    expect(_fieldText(tester, find.byKey(const ValueKey('description'))), MockData.lale.description);
    expect(find.text('VKN'), findsNothing);
    expect(find.text('IBAN'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('display-name')), 'Lale Fırın & Pasta');
    await tester.enterText(find.byKey(const ValueKey('description')), 'Mahallenin 30 yıllık fırını.');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final saved = await business(tester);
    expect(saved.displayName, 'Lale Fırın & Pasta');
    expect(saved.business.description, 'Mahallenin 30 yıllık fırını.');
    // Kilitli alanlara ve şubelere dokunulmadı.
    expect(saved.vkn, '6080412333');
    expect(saved.branches.single.id, MockData.laleBranch.id);

    // E9'a dönüldü, yeni ad başlıkta.
    expect(find.text('Kaydedildi'), findsOneWidget);
    expect(find.text('Tabela adı'), findsNothing);
    expect(find.text('Lale Fırın & Pasta'), findsOneWidget);

    await tester.tap(find.text('Müşterinin gördüğü profil'));
    await tester.pumpAndSettle();
    expect(find.text('Mahallenin 30 yıllık fırını.'), findsOneWidget);
    expect(find.text(MockData.laleBranch.workingHours!), findsOneWidget);
  });

  testWidgets('E9.a: logo seçilir; açıklama silinince null olur; boş ad gönderilmez', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantBusiness);
    await tester.tap(find.text('İşletme bilgileri'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('display-name')), ' ');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Müşterilerin göreceği işletme adını yaz.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('display-name')), 'Lale Pastanesi');
    await tester.enterText(find.byKey(const ValueKey('description')), '');
    await tester.tap(find.byKey(const ValueKey('pick-logo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galeriden seç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final saved = await business(tester);
    expect(saved.business.description, isNull);
    expect(saved.business.logoUrl, '/tmp/gunsonu-test-photo.jpg');
    expect(saved.displayName, 'Lale Pastanesi');
  });

  testWidgets('E9 → şube düzenle: form mevcut değerlerle dolu açılır, çalışma saati kaydedilir', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantBusiness);
    await _openBranchEdit(tester, MockData.laleBranch.id);

    expect(find.text('Şubeyi düzenle'), findsOneWidget);
    expect(find.text('Cihangir şubesi'), findsOneWidget);
    expect(find.text(MockData.laleBranch.address), findsOneWidget);
    expect(find.text('0212 555 01 14'), findsOneWidget);
    expect(_fieldText(tester, find.byKey(const ValueKey('working-hours'))), MockData.laleBranch.workingHours);

    await tester.enterText(find.byKey(const ValueKey('working-hours')), 'Her gün 07:00–22:00');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final branch = (await business(tester)).branches.single;
    expect(branch.workingHours, 'Her gün 07:00–22:00');
    expect(branch.name, 'Cihangir şubesi');
    expect(branch.lat, MockData.laleBranch.lat);
    expect(find.text('Kaydedildi'), findsOneWidget);
    expect(find.text('Şubeyi düzenle'), findsNothing);

    await _openBranchSheet(tester);
    expect(find.text('Her gün 07:00–22:00'), findsOneWidget);
  });

  testWidgets('E9 → Şube ekle: yeni şube sunucuya yazılır ve listede görünür', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantBusiness);
    await _openBranchSheet(tester);
    await tester.ensureVisible(find.text('Şube ekle'));
    await tester.tap(find.text('Şube ekle'));
    await tester.pumpAndSettle();

    expect(find.text('Şube adı'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).at(0), 'Denizköşkler');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    // Adres ve harita noktası eksik: kayıt gitmez.
    expect(find.text('Açık adresi yaz.'), findsOneWidget);
    expect(find.text('Haritada şubenin yerini seç.'), findsOneWidget);
    expect((await business(tester)).branches, hasLength(1));

    await tester.enterText(find.byType(EditableText).at(1), 'Denizköşkler Mah. Sahil Cad. No:3, Avcılar/İstanbul');
    await tester.enterText(find.byKey(const ValueKey('working-hours')), 'Her gün 09:00–21:00');
    await tester.ensureVisible(find.byType(FlutterMap));
    await tester.drag(find.byType(FlutterMap), const Offset(40, 30));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final branches = (await business(tester)).branches;
    expect(branches, hasLength(2));
    expect(branches.last.name, 'Denizköşkler');
    expect(branches.last.workingHours, 'Her gün 09:00–21:00');
    expect(find.text('Kaydedildi'), findsOneWidget);
    // E9 özet satırı ikinci şubeyi sayar.
    expect(find.textContaining('+1'), findsOneWidget);
  });

  testWidgets('E1.a canlı: son şube silinemez (409 last_branch), mesaj gösterilir', (tester) async {
    // Tek şube → last_branch.
    await pumpMerchant(tester, AppRoutes.merchantBusiness);
    await _openBranchEdit(tester, MockData.laleBranch.id);
    await tester.ensureVisible(find.text('Şubeyi sil'));
    await tester.tap(find.text('Şubeyi sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(find.text('En az bir şube kalmalı.'), findsOneWidget);
    expect(find.text('Şubeyi düzenle'), findsOneWidget);
    expect((await business(tester)).branches, hasLength(1));
  });

  testWidgets('E1.a canlı: ilanı olan şube silinemez (409 branch_in_use), boş şube silinir', (tester) async {
    final added = (await tester.runAsync(
      () => repo.createBranch(
        const BranchInput(
          localId: 'x',
          name: 'Denizköşkler',
          address: 'Denizköşkler Mah. Sahil Cad. No:3, Avcılar/İstanbul',
          lat: 40.98,
          lng: 28.72,
        ),
      ),
    ))!;
    await pumpMerchant(tester, AppRoutes.merchantBusiness);
    await _openBranchEdit(tester, MockData.laleBranch.id);
    await tester.ensureVisible(find.text('Şubeyi sil'));
    await tester.tap(find.text('Şubeyi sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(find.text('Bu şubenin ilanı ya da siparişi var; silinemez.'), findsOneWidget);
    expect((await business(tester)).branches, hasLength(2));

    await tester.tap(find.byTooltip('Kapat'));
    await tester.pumpAndSettle();
    await _openBranchEdit(tester, added.id);
    await tester.ensureVisible(find.text('Şubeyi sil'));
    await tester.tap(find.text('Şubeyi sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sil'));
    await tester.pumpAndSettle();
    expect(find.text('Şube silindi'), findsOneWidget);
    expect((await business(tester)).branches.single.id, MockData.laleBranch.id);
  });

  testWidgets('E1.a: klavye açıkken Kaydet klavyenin üstünde kalır', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantBusiness);
    await _openBranchEdit(tester, MockData.laleBranch.id);
    tester.view.viewInsets = const FakeViewPadding(bottom: 1100); // 400 mantıksal piksel klavye
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final screenHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(tester.getRect(find.text('Kaydet')).bottom, lessThanOrEqualTo(screenHeight - 400));
    // Form kaydırılabilir: en alttaki alan görünür alana getirilebilir.
    await tester.ensureVisible(find.byKey(const ValueKey('working-hours')));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(const ValueKey('working-hours'))).bottom, lessThanOrEqualTo(screenHeight - 400));
  });

  testWidgets('E9: Ayarlar satırı ayarlar rotasını açar; kilitli alan notu ve destek adresi görünür', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantBusiness);
    expect(
      find.text('Unvan, VKN ve IBAN değişikliği yeniden onay gerektirir; destekle iletişime geç.'),
      findsOneWidget,
    );
    expect(find.text('destek@sondilim.com'), findsOneWidget);
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('AYARLAR'), findsOneWidget);
  });
}
