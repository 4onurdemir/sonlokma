# Son Dilim — Flutter mimarisi

Ekran yazan her ajan bunu okur. Kaynaklar: tasarım `araştırma/hackathon/tasarim/mobil-ekranlar.html` (BİREBİR),
şartname `sonlokma-backend/docs/ekran-sartnamesi.md` (başındaki GÜNCEL KARARLAR eski satırları ezer),
API `sonlokma-backend/docs/api-sozlesmesi.md`.

## Çalıştırma

```bash
flutter pub get
flutter run --dart-define=MOCK=true                                # backend'siz, bellekte sahte veri
flutter run --dart-define=API_BASE=http://10.0.2.2:8000            # emülatör → Mac'te `php artisan serve`
flutter run --dart-define=API_BASE=http://192.168.1.20:8000        # gerçek telefon → aynı Wi-Fi'deki Mac
flutter run                                                        # canlı (varsayılan https://sondilim.com)
flutter build apk --release                                        # canlıya bağlanan release (imza: android/key.properties)
flutter analyze && flutter test                                    # teslimden önce ikisi de temiz
```

- `API_BASE` kök alan adı ya da `/api/v1/app` ile biten tam adres olabilir (`core/config/env.dart`). Varsayılan
  canlı: `https://sondilim.com`. Yerelde `php artisan serve --host 0.0.0.0` + IP kullan.
- Düz HTTP yalnız **debug** derlemede açık (`android/app/build.gradle.kts`, `usesCleartextTraffic`). Release HTTPS
  ister; yerel release denemesi için `ALLOW_HTTP=1 flutter build apk --release --dart-define=API_BASE=http://...`.
- Görünen ad TEK yerde: `android/app/src/main/res/values/strings.xml` → `app_name`. Kod `AppInfo.name` okur
  (`core/config/app_info.dart`, `main`'de bir kez yüklenir); ekrana ad yazma. iOS adı ayrıca `ios/Runner/Info.plist`.
- Dış adresler (API, güncelleme, OSM karo, Nominatim, destek e-postası) yalnız `core/config/env.dart`.
- Uygulama içi güncelleme (`features/update/`): açılışta ve öne gelişte, en çok saatte bir `AppEnv.updateUrl`
  (`<API kökü>/downloads/version.json`) okunur; build numarası küçükse "Yeni sürüm var" diyaloğu, `min_version_code`
  altındaysa zorunlu. Yayın: `sonlokma-backend/deploy/release-apk.sh` (sürümü artırır, APK + version.json üretir).
- İmza: `android/key.properties` (git'e girmez; anahtar `~/Backups/server-secrets/gunsonu-keystore/`). Yoksa release
  debug anahtarıyla imzalanır ve gradle uyarır. `applicationId` ve anahtar DEĞİŞMEZ (güncelleme zinciri kopar).
- Mock hesapları (şifre `12345678`, her kod `123456`): `musteri@gunsonu.test`, `esnaf@gunsonu.test` (onaylı, Lale
  Pastanesi), `yeniesnaf@` (işletme yok → E1), `bekleyen@` (→ E2), `askida@` (→ O6), `dogrulanmamis@` (→ O4).

## Klasör yapısı (feature-first)

```
lib/
  main.dart, app.dart            # ProviderScope, MaterialApp.router, tr yerel ayarı
  core/
    config/env.dart              # MOCK, API_BASE, UPDATE_URL, dış adresler · app_info.dart: ad + build no
    theme/                       # AppColors (+AppPalette), AppTextStyles, AppSpacing, AppRadius, AppTheme, theme_controller
    api/                         # ApiClient (dio), ApiException, AuthInterceptor, TokenStorage
    router/                      # routes.dart (yollar), app_router.dart, auth_redirect.dart, shells.dart
    models/                      # domain.dart: Listing, Business, Branch, Order, FoodCategory, LabeledValue, Paginated
    mock/mock_data.dart          # mock örnek veri + MockIds (Lale Pastanesi, Avcılar)
    utils/                       # formatters.dart (Fmt), validators.dart, location_service.dart
    widgets/                     # ortak bileşenler; tek import: core/widgets/widgets.dart
  features/<auth|discover|listing|orders|profile|merchant>/
    data/        <x>_repository.dart (arayüz) · <x>_api_repository.dart · <x>_mock_repository.dart · modeller
    providers/   <x>_providers.dart (repository seçimi + FutureProvider'lar)
    presentation/screens/  <kod>_<ad>_screen.dart  ·  presentation/widgets/
```

Feature eşlemesi: `auth` O1–O6 · `discover` M1–M3 · `listing` M4, M5, M10 · `orders` M6–M9 · `profile` M11 · `merchant` E1–E9.

## Yeni ekran ekleme kuralı

1. Rota zaten tanımlı ve yer tutucu var (`PlaceholderScreen`). **Aynı dosyayı ve sınıf adını** (`M4IlanDetayScreen`)
   koruyarak içini yaz. Yeni alt ekran gerekiyorsa: `routes.dart`'a yol + `app_router.dart`'a `GoRoute`, dosya adı
   ekran koduyla (`m7b_checkin_screen.dart`, sınıf `M7bCheckinScreen`).
2. Yol dizesi yazma: `context.push(AppRoutes.listing(id))`. Sekme kökleri arasında `context.go(...)`, detaylara `push`.
   Sheet/dialog ekranları (M2.a, M3.a, M7.c, E5.a, E4.b) rota değildir: `showAppSheet` / `showConfirmDialog`.
3. Alt menülü ekranlar (sekme kökleri, M3, M11.a, E3.a) shell içinde; diğerleri tam ekran (alt menü yok) — tasarımla aynı.
4. Veri: ekran repository'yi değil provider'ı izler (`ref.watch(orderProvider(id))`). Yeni uç → önce arayüze yöntem,
   sonra **hem API hem mock** uygulaması (mock olmadan derleme kırılır, bu kasıtlı). Yanıt şekli sözleşme §1:
   `getData` (`{"data":{}}`), `getList`, `getPage` (sayfalı), `getJson/postJson` (sarmalanmamış).
5. Hata: repository `ApiException` fırlatır. Form → `e.field('alan')` alanın altına, `e.message` Snackbar/NoteBox.
   401 ve askı 403'ü interceptor yakalar (misafir Keşfet'e / O6'ya yönlendirir); ekranda ayrıca ele alma.
6. Durumlar (şartname "Genel durum davranışları"): yükleniyor → `Skeleton*`, hata → `ErrorState(onRetry:)`,
   boş → `EmptyState`. `AsyncView(value:, data:)` üçünü birden yapar.
7. Metinler şartnamedekiyle birebir, Türkçe. Para `Fmt.money`, uzaklık `Fmt.distance`, saat `Fmt.pickupWindow`.

## Tema kullanımı

- Renk sabiti yazma: `AppColors.heading` (başlık/fiyat/ikon/seçili kenar; açıkta espresso, koyuda krem),
  `primary` (yalnız koyu üst bar/TabHeader ZEMİNİ + üstünde `onPrimary`), `secondary` (bakır), `accent` (latte, ana
  buton), `background`, `surface`, `ink`, `mute`, `line`, `line2`, durum `ok/warn/err` + `*Soft` zeminler. Dolgu +
  üstü metin çift kullanılır: `heading/onHeading`, `control/onControl` (onay kutusu, anahtar), `accent/onAccent`,
  `secondary/onSecondary`, `ok/onOk`, `err/onErr`; dolgu üstüne `Colors.white` yazma.
- Koyu tema: tokenlar sabit değil, etkin paletten okuyan **getter** (`core/theme/app_colors.dart`: `AppPalette.light`
  / `AppPalette.dark`, geçiş `AppColors.apply`). Bu yüzden `AppColors.x` ve renkli `AppTextStyles.x` **`const` ifade
  içinde ve varsayılan parametre değeri olarak kullanılamaz** (`const Text(..., style: AppTextStyles.h1)` derlenmez;
  parametre `Color? renk` + gövdede `renk ?? AppColors.x`). Toplu düzeltme: `python3 tool/deconst.py` (argümansız;
  const hatası kalmayana dek döner, sonra `dart fix` ile const'ı alt ifadelere geri koyar).
- Yeni token: `AppPalette`'e alan + `light` ve `dark` değerleri + `AppColors`'a getter; koyu değerin kontrastını
  `test/core/theme_test.dart` listesine ekle. Harita karosu açık kalır: karo üstüne çizilen pin/çizgi `mapInk`.
- Tema kipi (açık/koyu; varsayılan HER ZAMAN açık): `themeModeProvider` (`theme_controller.dart`), güvenli depoda
  saklanır, `main` ilk kareden önce okur. Telefonun koyu modu izlenmez; koyu yalnız kullanıcı Ayarlar'dan seçerse
  açılır (kayıt yok / okunamadı / eski "system" kaydı → açık; parlaklık `themeBrightness(mode)`). Kip değişince
  `GunSonuApp` paleti değiştirir ve bütün element ağacını yeniden çizdirir (State/kaydırma/rota korunur). Rengi `initState`'te ya da alanda saklama, `build`'de oku;
  `CustomPainter` rengi parametre alsın ve `shouldRepaint`'te karşılaştırsın. Testte palet her testten sonra açığa döner.
- Yazı: `AppTextStyles.h1/h2/h3` (Bricolage, başlık), `body`, `bodyMute`, `small`, `caption`, `label`, `overline`,
  `link`, `priceNew/priceOld`. Fontlar `assets/fonts` altında gömülü (internetsiz çalışır).
- Ölçü: `AppSpacing.page` (16 yan boşluk), `AppRadius.card` (16), `button` (14), `md` (12, input), `sheet` (28).
- İkon: Material Symbols Rounded → `Icons.<ad>_rounded` (dolu); boş hâli gerekiyorsa `_outlined`.

## Ortak bileşenler (`core/widgets/widgets.dart`)

`AppButton` (primary/secondary/outline/tonal/text/danger/success; large/medium/small; `loading`) · `AppCard`,
`AppListCard` + `AppListTile` · `PriceRow` + `DiscountTag` · `AppBadge` (+ `AppBadge.orderStatus`) · `NoteBox` ·
`EmptyState` · `ErrorState` + `OfflineBanner` · `Skeleton`, `SkeletonListingGrid`, `SkeletonList` · `AppSnack.show`
(context gerekmez) · `showAppSheet` / `AppSheet` · `showConfirmDialog` · `CodeInput.six()` / `CodeInput.four()` ·
`AppTextField` (şifre gözü otomatik, `errorText` sunucu hatası) · `AppLogo` · `IllustrationIcon` · `TabHeader`
(koyu sekme başlığı) · `AppBottomNav` · `AsyncView` · `PlaceholderScreen`.

## Oturum ve yönlendirme

- `authControllerProvider` (Notifier) tek kaynak: `status`, `session` (`me`), `locationPrompted`, `blocked`.
  `sessionProvider` kısayol. Çıkış: `ref.read(authControllerProvider.notifier).logout()`; oturum tazele: `refreshSession()`.
- `core/router/auth_redirect.dart` şartname §0.1'i uygular: O1 → misafir ya da müşteri (ilk kez O5) → Keşfet / O4 / O6 /
  esnaf → E1 (işletme yok) · E2 (bekliyor/reddedildi) · E3 (onaylı). Esnaf `/esnaf/...` dışına, müşteri içine giremez.
- **Misafir modu** (oturumsuz = `AuthStatus.unauthenticated`): açık rotalar `AppRoutes.guestCanOpen` (Keşfet M1–M3,
  Vitrin, `/ilan/:id`, `/isletme/:id`, O5, giriş akışı); başka her rota girişe gider. Hesap isteyen eylem rota açıyorsa
  ek kod yok (`context.push(AppRoutes.checkout(id))` → giriş ekranı üstüne açılır); rota açmıyorsa (raporla, sekme)
  `requireLogin(context, returnTo: ...)`. Girişten/kayıttan sonra müşteri istediği rotaya döner (tek değer:
  `AuthController.returnTo`; esnafta atılır). Çıkış / hesap silme / 401 → misafir Keşfet.
- Misafire açık ekranda oturum isteyen uç çağırma: provider `sessionProvider`'ı izleyip misafirde istek atmadan boş
  dönsün (`addressesProvider`, `activeOrderCountProvider`). Siparişlerim/Profil sekmeleri oturum yokken kurulmaz.
- Müşteri shell: Keşfet · Vitrin · Siparişlerim (aktif sipariş rozeti) · Profil. Esnaf shell: Ana sayfa · Siparişler ·
  **Teslim et** (öne çıkan) · Analitik · İşletmem. Her sekme kendi yığını; aynı sekmeye ikinci dokunuş köke döner.
- Sistem geri tuşu tek yerde: `core/router/back_handler.dart` (`AppBackButtonDispatcher`, `app.dart`'ta bağlı). Önce
  go_router dener (sheet/dialog, ekranın `PopScope`'u, sekme yığını, `push`). Kimse geri gidemiyorsa: ilk sekme kökünde
  "Çıkmak için tekrar geri bas" (2 sn), başka her yerde `homeFor`'a döner. Ekrana ayrıca çıkış/ana sayfa `PopScope`'u yazma.

## Rehber (`features/guide/`)

- İlk açılış tanıtımı: `GuideIntroScreen` (4 sayfa), rota `AppRoutes.intro` (`/tanitim`). `authRedirect(..., showIntro:)`
  yalnız MİSAFİRE, O5/Keşfet'ten önce, bir kez zorlar; oturumu açık gelen kullanıcıda `bootstrap` bayrağı yazar.
  Ayarlar → "Nasıl çalışır?" `reset()` + `push(AppRoutes.introReplay)` (oturumluya da açık, kimseye zorlanmaz).
- Bayraklar güvenli depoda (`TokenStorage.readFlag/writeFlag`): `guide_intro_seen`, `guide_coach_customer_seen`,
  `guide_coach_merchant_seen`. `guideControllerProvider` (`GuideState`) senkron okunur; `load()` `bootstrap` içinde
  (splash bitmeden). Yüklenmeden (`loaded=false`) hiçbir şey gösterilmez; testte de varsayılan budur.
- İpucu turu: `showCoachMarks(context, steps)` root `Overlay`'e tek giriş ekler; ağaçta/ekranda olmayan hedef atlanır.
  Hedef anahtarları `GuideKeys` (`guide_keys.dart`), adımlar `customerCoachSteps()` / `merchantCoachSteps()`. Bir
  GlobalKey tek canlı widget'ta durur: `DiscoverTopBar(guideTargets: true)` yalnız M1'de; alt menü öğesi `AppNavItem.key`.
- Tetikleme: ana ekranı saran `CoachTrigger(role:, location:)` (M1 Keşfet, E3). Koşul: rol oturumu açık, etkin rota
  `location`, üstte sheet/dialog yok; ilk kareden 600 ms sonra, bir kez. Rota değişince, oturum kapanınca ya da geri
  tuşunda (`AppBackButtonDispatcher` → `dismissCoachMarks()`) tur kalkar. M1'de ilan kartı olmadığından `listingCard`
  adımı orada atlanır.

## Mock / gerçek geçişi

Her `<x>RepositoryProvider` `AppEnv.useMock`'a bakar. Mock veriler `core/mock/mock_data.dart` (bugünün tarihiyle
teslim aralıkları). Gerçek uç yolları sözleşmeyle (`api-sozlesmesi.md`) doğrulandı; yeni uç eklerken yolu sözleşmeden al.

İş kuralları (komisyon %, iptal penceresi, en uzun teslim aralığı) istemcide sabit DEĞİL: `businessRulesProvider`
(`discover_providers.dart`) `<API kökü>/api/v1/settings/gun_sonu` ucunu uygulama ömründe bir kez okur
(`AppEnv.businessRulesUrl`). Yüklenmediyse ekran sayıyı/yüzdeyi göstermez; sahte varsayılan yazma.
