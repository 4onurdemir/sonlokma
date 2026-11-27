import 'package:flutter/material.dart';

import '../../../../core/config/app_info.dart';
import '../../../../core/config/env.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';

enum LegalDoc { terms, kvkk }

/// Kullanım koşulları / KVKK aydınlatma metni sheet'i (O3). Demo metni; hukuki metin değildir.
Future<void> showLegalSheet(BuildContext context, LegalDoc doc) {
  final (title, body) = switch (doc) {
    LegalDoc.terms => (
      'Kullanım koşulları',
      '${AppInfo.name}, esnafın gün sonunda kalan ürünlerini indirimli ilan etmesini ve müşterinin bu ürünleri '
          'uygulama üzerinden satın alıp dükkândan teslim almasını sağlar.\n\n'
          '• Ödeme teslim onayına kadar platformda emanette bekler.\n'
          '• Teslim aralığında gelmeyen müşterinin ödemesi esnafa aktarılır.\n'
          '• İptal, teslim aralığı başlamadan 60 dakika öncesine kadar ücretsizdir.\n'
          '• Ürün içeriği ve alerjen bilgisinin doğruluğundan esnaf sorumludur.\n\n'
          'Bu sürüm hackathon demosudur; ödeme akışı taklittir, gerçek para çekilmez.',
    ),
    LegalDoc.kvkk => (
      'KVKK aydınlatma metni',
      'Ad soyad, e-posta ve sipariş bilgilerin hesabını yönetmek ve siparişlerini tamamlamak için işlenir. '
          'Konumun yalnızca yakındaki ilanları göstermek, uzaklığı hesaplamak ve dükkândayken check-in '
          'yapabilmen için kullanılır; arka planda izlenmez.\n\n'
          'Verilerin üçüncü kişilere satılmaz. Hesabını ve verilerini silmek için '
          '${AppEnv.supportEmail} adresine yazabilirsin.',
    ),
  };
  return showAppSheet<void>(
    context,
    title: title,
    child: Text(body, style: AppTextStyles.body.copyWith(height: 1.6)),
    footer: AppButton(label: 'Kapat', variant: AppButtonVariant.tonal, onPressed: () => Navigator.of(context).pop()),
  );
}
