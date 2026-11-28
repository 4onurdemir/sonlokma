import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/models/domain.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/features/auth/providers/auth_providers.dart';
import 'package:gunsonu/features/merchant/presentation/screens/e1_isletme_kaydi_screen.dart';

import 'merchant_test_helpers.dart';

AppSession _session({String? status, String? reason}) => AppSession(
  user: const AppUser(id: 'u1', name: 'Ahmet Lale', email: 'esnaf@gunsonu.test', emailVerified: true),
  profile: const AppProfile(role: LabeledValue('merchant', 'Esnaf'), status: LabeledValue('active', 'Aktif')),
  business: status == null
      ? null
      : SessionBusiness(
          id: 'b1',
          displayName: 'Lale Pastanesi',
          status: LabeledValue(status, status),
          rejectionReason: reason,
        ),
);

void main() {
  setUp(merchantTestSetUp);

  test('VKN ve IBAN doğrulama', () {
    expect(isValidVkn('6080412333'), isTrue);
    expect(isValidVkn('6080412337'), isFalse);
    expect(isValidIban('TR33 0006 1005 1978 6457 8413 26'), isTrue);
    expect(isValidIban('TR12 0006 4000 0011 2345 6789 01'), isFalse);
  });

  testWidgets('E1: adım 1 hataları → geçerli bilgi → adım 2 levha → adım 3 şubeler', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantRegister);
    expect(find.text('İşletme kaydı'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);

    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.text('Vergi levhasındaki unvanı yaz.'), findsOneWidget);
    expect(find.text('Geçerli bir TR IBAN yaz.'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Lale Pastanesi');
    await tester.enterText(fields.at(1), 'Lale Pastacılık Gıda Ltd. Şti.');
    await tester.enterText(fields.at(2), '6080412333');
    await tester.enterText(fields.at(3), '330006100519786457841326');
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);

    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.text('Vergi levhası fotoğrafı gerekli.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pick-tax-plate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galeriden seç'));
    await tester.pumpAndSettle();
    expect(find.text('Yüklendi'), findsOneWidget);

    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();
    expect(find.text('3/3'), findsOneWidget);
    await tester.tap(find.text('Başvuruyu gönder'));
    await tester.pumpAndSettle();
    expect(find.text('En az bir şube ekle.'), findsOneWidget);

    await tester.tap(find.text('Şube ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Şube adı'), findsOneWidget);
    expect(find.text('Kaydet'), findsOneWidget);
  });

  testWidgets('E1.a: boş adres ve seçilmemiş konum hataları', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantBranchNew);
    expect(find.text('Şube ekle'), findsOneWidget);
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Açık adresi yaz.'), findsOneWidget);
    expect(find.text('Haritada şubenin yerini seç.'), findsOneWidget);
  });

  testWidgets('E2: inceleniyor → başvuru özeti açılır', (tester) async {
    await pumpMerchant(
      tester,
      AppRoutes.merchantPending,
      overrides: [sessionProvider.overrideWithValue(_session(status: 'pending'))],
    );
    expect(find.text('Başvurun inceleniyor'), findsOneWidget);
    expect(find.text('Ekibimiz başvurunu inceliyor'), findsOneWidget);
    expect(find.textContaining('Ön kontrol'), findsNothing);
    await tester.tap(find.text('Başvuru özeti'));
    await tester.pumpAndSettle();
    expect(find.text('Şube sayısı'), findsOneWidget);
  });

  testWidgets('E2: onay beklerken Ayarlar ikonu Ayarlar rotasını açar', (tester) async {
    await pumpMerchant(
      tester,
      AppRoutes.merchantPending,
      overrides: [sessionProvider.overrideWithValue(_session(status: 'pending'))],
    );
    await tester.tap(find.byTooltip('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('AYARLAR'), findsOneWidget);
  });

  testWidgets('E1: üst barda Ayarlar ikonu var', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantRegister);
    expect(find.byTooltip('Ayarlar'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
  });

  testWidgets('E2: inceleniyor → Bilgileri düzenle → E1 dolu', (tester) async {
    await pumpMerchant(
      tester,
      AppRoutes.merchantPending,
      overrides: [sessionProvider.overrideWithValue(_session(status: 'pending'))],
    );
    await tester.ensureVisible(find.text('Bilgileri düzenle'));
    await tester.tap(find.text('Bilgileri düzenle'));
    await tester.pumpAndSettle();
    expect(find.text('İşletme kaydı'), findsOneWidget);
    expect(find.text('Lale Pastacılık Gıda Ltd. Şti.'), findsOneWidget);
  });

  testWidgets('E2: reddedildi → gerekçe + Bilgileri düzelt → E1 dolu', (tester) async {
    await pumpMerchant(
      tester,
      AppRoutes.merchantPending,
      overrides: [
        sessionProvider.overrideWithValue(
          _session(status: 'rejected', reason: 'Levhadaki unvan girdiğin unvanla uyuşmuyor.'),
        ),
      ],
    );
    expect(find.text('Başvurun onaylanmadı'), findsOneWidget);
    expect(find.textContaining('Levhadaki unvan'), findsOneWidget);
    await tester.tap(find.text('Bilgileri düzelt ve tekrar gönder'));
    await tester.pumpAndSettle();
    expect(find.text('İşletme kaydı'), findsOneWidget);
    expect(find.text('Lale Pastacılık Gıda Ltd. Şti.'), findsOneWidget);
  });

  testWidgets('E2: onaylandı → kutlama ekranı', (tester) async {
    await pumpMerchant(
      tester,
      AppRoutes.merchantPending,
      overrides: [sessionProvider.overrideWithValue(_session(status: 'approved'))],
    );
    expect(find.text('İşletmen onaylandı!'), findsOneWidget);
    expect(find.text('Bilgileri düzenle'), findsNothing);
    expect(find.text('İlan oluştur'), findsOneWidget);
  });

  testWidgets('E9: işletme bilgileri + çıkış dialogu', (tester) async {
    await pumpMerchant(tester, AppRoutes.merchantBusiness);
    expect(find.text('Lale Pastanesi'), findsOneWidget);
    expect(find.text('TR•• •••• 1326'), findsOneWidget);
    await tester.tap(find.text('Müşterinin gördüğü profil'));
    await tester.pumpAndSettle();
    expect(find.text('Cihangir şubesi'), findsOneWidget);
    await tester.tap(find.byTooltip('Kapat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(find.text('Çıkış yapmak istiyor musun?'), findsOneWidget);
  });
}
