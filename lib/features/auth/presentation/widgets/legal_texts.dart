import 'package:flutter/material.dart';

import '../../../../core/config/app_info.dart';
import '../../../../core/config/env.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';

enum LegalDoc { terms, kvkk }

/// Aydınlatma metninin web sürümü (backend'deki `privacy` sistem sayfası).
const String kvkkWebUrl = 'https://sondilim.com/gizlilik-politikasi';

/// KVKK aydınlatma metni. Web sürümüyle ([kvkkWebUrl]) aynı içerik; değişirse ikisi birlikte güncellenir.
String kvkkText() =>
    'Son güncelleme: 28 Kasım 2026\n\n'
    'Bu bir hackathon demosudur. ${AppInfo.name}, GreenCode Hackathon (27–28 Kasım 2026) için geliştirilmiş bir demo '
    'projesidir; ticari bir hizmet değildir. Ödeme adımı taklittir: gerçek para çekilmez. Lütfen gerçek kart bilgisi girme.\n\n'
    '1. Veri sorumlusu\n'
    '${AppInfo.name} (https://sondilim.com). Unvan: [doldurulacak]. Adres: [doldurulacak]. '
    'İletişim: ${AppEnv.supportEmail}\n\n'
    '2. Hangi verileri, neden işliyoruz?\n'
    '• Hesap: ad soyad, e-posta ve hesap türü (müşteri/esnaf). Şifren yalnızca tek yönlü özet (hash) olarak saklanır. '
    'Doğrulama ve şifre sıfırlama kodları kısa süreli tutulur.\n'
    '• Konum: izin verirsen yakındaki ilanları göstermek ve uzaklığı hesaplamak için kullanılır; bu aramalar kaydedilmez. '
    'Kaydettiğin adresler hesabında saklanır. "Dükkândayım" dediğinde konumun yalnız şubeye uzaklığı hesaplamak için '
    'kullanılır; siparişe check-in zamanı ve metre cinsinden uzaklık yazılır, koordinatların saklanmaz. Konumun arka planda izlenmez.\n'
    '• Sipariş ve teslim: ilan, adet, tutar, sipariş durumu, teslim kodu (QR ve 4 haneli kod), check-in, teslim ve iptal '
    'zamanları, kurtarılan tutar ve kg, puan ve yorumların, raporların. Gelmeme ve iptal geçmişin güven puanını etkiler.\n'
    '• Ödeme (taklit): kart numarası, son kullanma tarihi ve güvenlik kodu yalnız biçim kontrolü için kullanılır, saklanmaz. '
    'Siparişte yalnızca kartın son 4 hanesi ve taklit işlem numarası tutulur.\n'
    '• Esnaf başvurusu: unvan, tabela adı, VKN, IBAN, vergi levhası görseli, logo ve kapak, şube adresi, konumu ve telefonu.\n'
    '• Vergi levhası yapay zekâ ön kontrolü: levha görseli OpenRouter üzerinden bir yapay zekâ modeline gönderilir; '
    'model VKN ve unvanı okur, sistem bunları başvuruyla karşılaştırır. Onay ya da red kararını yönetici verir.\n'
    '• Teknik kayıtlar: IP adresi, istek zamanı, cihaz ve uygulama bilgisi (güvenlik ve hata ayıklama için).\n\n'
    '3. Hukuki sebepler\n'
    'KVKK md. 5/2: sözleşmenin kurulması ve ifası (c), hukuki yükümlülük (ç), bir hakkın tesisi ve korunması (e), '
    'güvenlik ve kötüye kullanımı önleme için meşru menfaat (f).\n\n'
    '4. Aktarım\n'
    '• Esnafa: siparişi teslim edebilmesi için kısaltılmış adın ve sipariş bilgilerin.\n'
    '• Hetzner (Almanya): sunucu barındırma.\n'
    '• Resend (ABD): e-posta gönderimi (e-posta adresin, adın, doğrulama ve sıfırlama e-postaları).\n'
    '• OpenRouter (ABD): vergi levhası ön kontrolü (levha görseli, yönlendirdiği model sağlayıcısıyla birlikte).\n'
    'Bunlar KVKK md. 9 kapsamında yurt dışına aktarımdır; dayanak ve güvenceler: [doldurulacak]. '
    'Verilerin satılmaz, reklam için kullanılmaz.\n\n'
    '5. Saklama süresi\n'
    'Hesabın açık kaldığı sürece. Silme talebinden sonra en geç 30 gün içinde silinir ya da anonimleştirilir. '
    'İstek kayıtları 14, uygulama kayıtları 30, denetim kayıtları 365 gün sonra otomatik silinir. '
    'Demo veritabanı hackathon sonrasında sıfırlanabilir ya da silinebilir.\n\n'
    '6. Hakların (KVKK md. 11)\n'
    'Verilerinin işlenip işlenmediğini öğrenme, bilgi isteme, amacını ve amaca uygun kullanılıp kullanılmadığını öğrenme, '
    'aktarıldığı üçüncü kişileri bilme, düzeltme, silme ya da yok etme isteme, bunların aktarılan kişilere bildirilmesini '
    'isteme, yalnız otomatik analizle aleyhine çıkan sonuca itiraz etme ve zararın giderilmesini isteme.\n\n'
    '7. Başvuru\n'
    'Kayıtlı e-posta adresinden ${AppEnv.supportEmail} adresine yaz. Hesabını silmek için de bu adresi kullan. '
    'Başvurun en geç 30 gün içinde ücretsiz yanıtlanır (KVKK md. 13). Yanıttan memnun kalmazsan Kişisel Verileri '
    'Koruma Kurulu\'na şikâyette bulunabilirsin.\n\n'
    'Web sürümü: $kvkkWebUrl';

/// Kullanım koşulları / KVKK aydınlatma metni sheet'i (O3, M11). Demo projesinin metni.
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
          'Bu sürüm hackathon demosudur; ödeme akışı taklittir, gerçek para çekilmez. '
          'Sorular için: ${AppEnv.supportEmail}',
    ),
    LegalDoc.kvkk => ('KVKK aydınlatma metni', kvkkText()),
  };
  return showAppSheet<void>(
    context,
    title: title,
    child: Text(body, style: AppTextStyles.body.copyWith(height: 1.6)),
    footer: AppButton(label: 'Kapat', variant: AppButtonVariant.tonal, onPressed: () => Navigator.of(context).pop()),
  );
}
