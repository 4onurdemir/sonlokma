# sonlokma — Son Dilim Flutter uygulaması

Önce `docs/flutter-mimari.md` oku (klasör yapısı, yeni ekran kuralı, tema, mock/gerçek geçişi, komutlar).

- Tasarım BİREBİR: `/Applications/httpdocs/araştırma/hackathon/tasarim/mobil-ekranlar.html` (büyük; grep/offset ile oku).
- Şartname: `/Applications/httpdocs/sonlokma-backend/docs/ekran-sartnamesi.md`; API: `.../docs/api-sozlesmesi.md`.
- Ekran dosyası = ekran kodu: `lib/features/<feature>/presentation/screens/m4_ilan_detay_screen.dart` → `M4IlanDetayScreen`.
  Yer tutucuyu aynı ad ve yolla doldur; rota `core/router/` altında zaten tanımlı.
- Renk/yazı/ölçü yalnız `core/theme` tokenlarından; ortak bileşen `core/widgets/widgets.dart`. Metinler şartnameyle aynı.
- Repository yöntemi eklerken API + mock ikisini de yaz. Ekran provider izler; hata `ApiException`.
- Bitirmeden: `flutter analyze` temiz, `flutter test` yeşil, mock modda emülatörde (`Pixel_9_API_36`) dene.
- Çalıştır: `flutter run --dart-define=MOCK=true` · yerel backend: `--dart-define=API_BASE=http://10.0.2.2:8000` ·
  `API_BASE` verilmezse canlı (`https://sondilim.com`).
- Görünen ad tek yerde: `android/app/src/main/res/values/strings.xml` (`app_name`); kodda `AppInfo.name`. Dış adresler
  yalnız `core/config/env.dart`. Yayın: `sonlokma-backend/deploy/release-apk.sh` (imza `android/key.properties`).
- Backend reposuna (`sonlokma-backend`) yazma; uyuşmazlığı raporla.

## Sadelik

- Katman yalnız: repository (arayüz + api + mock) → Riverpod provider → ekran. UseCase/Entity/Mapper katmanı,
  kullanılmayan soyutlama, gereksiz paket yok. Tek kullanılan şey için genel çözüm yazma.
- Dart stil kuralları: `final`/`const`, null-safety, `flutter analyze` temiz. Flutter/Dart'ın yerleşik iyi uygulamaları.

## Performans ve bellek (zorunlu)

1. Widget: mümkün olan her yerde `const` constructor. Büyük `build` küçük `StatelessWidget`'lara bölünür; widget döndüren
   yardımcı metot yerine sınıf.
2. Liste: yalnız `ListView.builder`/`SliverList` (tembel) + sayfalama (sözleşme `meta`). Sonsuz kaydırmada aynı anda tek
   istek. `shrinkWrap: true` ile iç içe uzun liste yok.
3. Riverpod: ekran provider'ları `autoDispose`, parametreliler `family`. Gereken alan `ref.watch(p.select(...))`.
   Bütün ekranı yeniden çizen geniş `watch` yok.
4. Görsel: `cached_network_image` + `memCacheWidth`/`memCacheHeight` = gösterim boyutu × devicePixelRatio (tam boyut
   decode yok). Yer tutucu ve hata widget'ı hafif. `image_picker`: `maxWidth: 1280`, `imageQuality: 80`.
5. Harita: 2000+ işletme var. Pinler yalnız görünen alan/yarıçap için çekilir; harita hareketinde 400 ms debounce;
   marker sayısı sınırlı (gerekirse en yakın N); marker widget'ı basit; `userAgentPackageName` (OSM kuralı).
6. Kaynak temizliği: AnimationController, TextEditingController, ScrollController, FocusNode, MobileScannerController,
   Timer `dispose` edilir; geolocator/stream abonelikleri iptal; ekran kapanınca dio `CancelToken`; async sonrası
   `setState` öncesi `mounted`.
7. Ağ: arama ve filtrede debounce; aynı veri için tekrarlı istek yok (provider cache); makul zaman aşımı.
8. Animasyon: yükleme animasyonu (`GunSonuLoader`) `RepaintBoundary` içinde; görünmezken (TickerMode) durur.
9. Ölçüm: ekranlar bitince `flutter run --profile` + DevTools: kaydırma/harita jank'siz mi, ekranlar arası gidip
   gelince bellek geri iniyor mu.
10. Release: `sonlokma-backend/deploy/release-apk.sh` (universal + arm64 APK). `--split-per-abi` KULLANMA: versionCode'u
    ABI'ye göre kaydırır (arm64 → 2000+N), güncelleme zinciri bozulur; arm64 için `--target-platform android-arm64`. Gereksiz asset yok;
    fontlar yalnız kullanılan ağırlıklar.
