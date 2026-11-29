# Son Dilim

**Son dilim de değerlendirilsin. Gün sonu lezzetleri, uygun fiyata.**

Son Dilim'in Android uygulaması. Fırın, pastane ve lokantalar gün sonunda ellerinde kalan ürünü indirimli ilan ediyor. Müşteri yakınındaki ilanı buluyor, uygulamadan ödüyor ve ürünü dükkândan QR kodla ya da 4 haneli kodla teslim alıyor.

- Canlı: [sondilim.com](https://sondilim.com)
- APK: [sondilim.com/downloads/son-dilim.apk](https://sondilim.com/downloads/son-dilim.apk) (1.0.3)

<p>
  <img src="docs/e2e-kanit/g04-misafir-kesfet-harita.png" width="200" alt="Keşfet: haritada yakındaki ilanlar">
  <img src="docs/e2e-kanit/g06-misafir-ilan-detayi.png" width="200" alt="İlan detayı: indirimli fiyat, teslim saati, stok">
  <img src="docs/e2e-kanit/b12-siparis-detay-qr-kod.png" width="200" alt="Sipariş: teslim için QR ve 4 haneli kod">
  <img src="docs/e2e-kanit/b17-teslim-kod-dogrulandi.png" width="200" alt="Esnaf: kod doğrulandı, teslim et">
</p>

## Hikâye

Son Dilim'i İAÜ Yazılım Kulübü'nün GreenCode Hackathon 2026'sı için yazdık. Konu mobil uygulamaydı. Yarışma 27 Kasım 17:00'de başladı, 28 Kasım 10:00'da bitti. Mobil uygulamayı bu 17 saat içinde sıfırdan yazdık; bu repodaki 59 commit o geceye ait. Sabah uygulama canlı API'ye bağlıydı, imzalı APK olarak indirilebiliyordu ve uygulama içi güncellemeyle 1.0.3 sürümüne gelmişti.

Fikir BM Sürdürülebilir Kalkınma Amaçları'nın 2. (Açlığa son) ve 12. (Sorumlu üretim ve tüketim) maddelerine dayanıyor: "Her mahallede gün sonu ürünü çöpe değil, sofraya."

## Ne yapıyor

Müşteri tarafında:

- Yakındaki ilanları haritada ya da listede görüyor, arıyor ve filtreliyor. "Eve dönüş" modunda iki nokta arasındaki hattın yakınındaki ilanlar çıkıyor.
- Hesap açmadan gezebiliyor. Satın almak isteyince giriş ekranı açılıyor, girişten sonra kaldığı yere dönüyor.
- Uygulamada ödüyor. Ödeme demo: kart bilgisi alınıyor ama para çekilmiyor.
- Sipariş ekranında teslim için QR kod ve 4 haneli kod var. "Dükkândayım" düğmesi konumla dükkânda olduğunu kaydediyor; esnaf teslimi onaylamazsa kanıt oluyor.
- Teslimden sonra esnafı puanlıyor. Profilde ne kadar yemek kurtardığını ve ne kadar tasarruf ettiğini görüyor.

Esnaf tarafında:

- Başvururken vergi levhası yüklüyor. Sunucu levhayı yapay zekâyla okuyup başvurudaki bilgilerle karşılaştırıyor; onayı yine de yönetici veriyor.
- İlan açıyor: fiyat, stok ve en fazla 3 saatlik teslim aralığı.
- Gelen siparişleri görüyor, müşterinin QR kodunu okutarak ya da kodunu girerek teslim ediyor ve müşteriyi puanlıyor.
- Kazanç ve analitik ekranı var, işletme ve şube bilgilerini düzenleyebiliyor.

İki tarafta da e-posta doğrulama ve şifre sıfırlama 6 haneli kodla yapılıyor (e-postadaki kod panodan yapıştırılabiliyor). Açık ve koyu tema, ilk açılışta tanıtım ve ipucu turu, uygulama içi güncelleme var.

Komisyon (%12), en uzun teslim aralığı (3 saat) ve ücretsiz iptal süresi (teslimden 1 saat öncesine kadar) uygulamaya gömülü değil, sunucudan okunuyor.

## Mimari

Uygulama Flutter ile yazıldı ve bir REST API'yle JSON üzerinden konuşuyor. Backend Laravel tabanlı ve kapalı kaynak; ayrı bir repoda duruyor, yönetim paneli de orada.

Uygulamada üç katman var: repository (arayüz, API uygulaması ve mock uygulaması), Riverpod provider ve ekran. Klasörler özelliğe göre ayrılıyor: `auth`, `discover`, `listing`, `orders`, `profile`, `merchant`, `guide`, `update`. Ayrıntılar [docs/flutter-mimari.md](docs/flutter-mimari.md) dosyasında.

Birkaç karar:

- Sipariş durumunu anlık göstermek için WebSocket yerine kısa aralıklı sorgulama kullanılıyor: müşterinin sipariş ekranı 8 saniyede, esnafın sipariş listesi 15 saniyede bir yenileniyor. Bu ölçekte en basit yol bu ve mobil ağda kopan bağlantıyla uğraşmak gerekmiyor.
- Uygulama Play Store'da değil, bu yüzden kendi güncelleme sistemi var. Açılışta ve uygulama öne geldiğinde (saatte en çok bir kez) sunucudaki `version.json` okunuyor. Yeni sürüm varsa APK indirilip Android yükleyicisine veriliyor; zorunlu sürüm de tanımlanabiliyor.
- Teslimde her siparişin tek kullanımlık bir QR anahtarı ve 4 haneli bir kodu var. Yanlış deneme sayısı sınırlı.
- Oturum anahtarı `flutter_secure_storage` ile Android Keystore'da şifreli saklanıyor.
- Harita OpenStreetMap karolarıyla, adres çözümleme Nominatim ile yapılıyor; Google Maps anahtarı gerekmiyor.

## Kullanılan paketler

`flutter_riverpod`, `go_router`, `dio`, `flutter_secure_storage`, `flutter_map` + `latlong2`, `geolocator`, `mobile_scanner` (QR okuma), `qr_flutter` (QR üretme), `image_picker`, `cached_network_image`, `intl`, `url_launcher`, `package_info_plus`, `open_filex` ve `path_provider` (güncelleme için APK indirme ve kurma).

## Yerelde çalıştırma

Dart SDK `^3.12.2` gerekiyor.

```bash
flutter pub get
flutter run --dart-define=MOCK=true                        # backend'siz, sahte veriyle
flutter run                                                # canlı API (https://sondilim.com)
flutter run --dart-define=API_BASE=http://10.0.2.2:8000    # kendi backend'in (emülatörden)
```

`MOCK=true` ile bütün ekranlar bellekteki sahte veriyle çalışıyor. Hazır hesapların şifresi `12345678`, her doğrulama kodu `123456`:

| Hesap | Ne görürsün |
|---|---|
| `musteri@gunsonu.test` | Müşteri |
| `esnaf@gunsonu.test` | Onaylı esnaf |
| `yeniesnaf@gunsonu.test` | İşletme kaydı olmayan esnaf |
| `bekleyen@gunsonu.test` | Onay bekleyen esnaf |
| `askida@gunsonu.test` | Askıya alınmış hesap |
| `dogrulanmamis@gunsonu.test` | E-postası doğrulanmamış hesap |

Mock modda e-posta gönderilmiyor, vergi levhası kontrolü yapılmıyor ve uygulama içi güncelleme kapalı. Bunlar sunucu tarafında çalışıyor.

`--dart-define` vermezsen uygulama canlı API'ye bağlanıyor; gerçek bir hesap açıp canlıdaki ilanları görebilirsin. `API_BASE` ile kendi sunucuna bağlamak için backend gerekiyor ve backend kodu açık değil.

Release derlemesi `flutter build apk --release` ile alınıyor. İmza bilgisi `android/key.properties` dosyasında ve repoda yok; dosya yoksa derleme debug anahtarıyla imzalanıyor.

## Testler

```bash
flutter analyze && flutter test
```

234 widget ve birim testi var, hepsi geçiyor. Ayrıca [docs/e2e-kanit/](docs/e2e-kanit/) altında emülatörde uçtan uca denemelerden alınmış 178 ekran görüntüsü duruyor. Görüntülerdeki hesaplar test hesabı, işletmeler demo için üretilmiş.

## Ekip

SpandTech:

- Onur Demir: mobil uygulama, backend, yönetim paneli
- Muhammed Ali Turan: Art Direktör (marka, arayüz ve sunum tasarımı)

## Lisans

Tüm hakları saklıdır.

---

## English summary

Son Dilim is an Android app for selling end-of-day food. Bakeries, patisseries and restaurants list what they have left at a discount; customers find nearby listings, pay in the app (demo payment, no money is charged) and pick the order up at the shop with a QR code or a 4-digit code.

We built it for the GreenCode Hackathon 2026 (İAÜ Software Club), which ran for about 17 hours from 27 to 28 November 2026. The mobile app was written from scratch during the event, and by the morning it was talking to the live API and downloadable as a signed APK with in-app updates.

The app is written in Flutter with Riverpod, go_router and Dio and talks to a closed-source Laravel REST API kept in a separate repository. Run it with `flutter run --dart-define=MOCK=true` to use in-memory fake data with no backend, or with no flags to use the live API at [sondilim.com](https://sondilim.com). It has 234 widget and unit tests.

Team SpandTech: Onur Demir (mobile app, backend, admin panel) and Muhammed Ali Turan (art director). All rights reserved.
