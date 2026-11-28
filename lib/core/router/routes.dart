/// Bütün rota yolları tek yerde. Ekranlarda yol dizesi yazma: `context.push(AppRoutes.listing(id))`.
///
/// Sekme kökleri (alt menülü) shell içindedir; detay/akış ekranları tam ekran (kök navigator).
abstract final class AppRoutes {
  // ---- Ortak (giriş öncesi) ----
  static const splash = '/'; // O1
  static const login = '/giris'; // O2
  static const register = '/kayit'; // O3
  static const verifyEmail = '/dogrula'; // O4 (?e=<e-posta>&s=<kalan sn>)
  static const forgot = '/sifremi-unuttum'; // O2.a
  static const forgotCode = '/sifremi-unuttum/kod'; // O2.b (?e=)
  static const forgotReset = '/sifremi-unuttum/yeni'; // O2.c (?e=&c=)
  static const locationPermission = '/konum-izni'; // O5
  static const suspended = '/askida'; // O6
  static const intro = '/tanitim'; // İlk açılış tanıtımı (misafir, bir kez)

  /// Ayarlar → "Nasıl çalışır?": tanıtım yeniden, oturumluya da açık (`push`; bitince geri döner).
  static const introReplay = '$intro?$introReplayParam=1';
  static const introReplayParam = 'tekrar';

  static String verifyEmailFor(String email, {int? resendIn}) =>
      Uri(path: verifyEmail, queryParameters: {'e': email, 's': ?resendIn?.toString()}).toString();
  static String forgotCodeFor(String email) => Uri(path: forgotCode, queryParameters: {'e': email}).toString();
  static String forgotResetFor(String email, String code) =>
      Uri(path: forgotReset, queryParameters: {'e': email, 'c': code}).toString();

  /// Giriş akışı rotaları: oturum açıkken buradan ana ekrana gidilir.
  static const publicRoutes = {splash, login, register, verifyEmail, forgot, forgotCode, forgotReset, suspended};

  // ---- Müşteri: sekmeler (shell) ----
  static const discover = '/kesfet'; // M1 Harita
  static const discoverList = '/kesfet/liste'; // M2 Liste
  static const goingHome = '/kesfet/eve-donus'; // M3
  static const showcase = '/vitrin'; // M10
  static const orders = '/siparislerim'; // M7
  static const profile = '/profil'; // M11
  static const addresses = '/profil/adreslerim'; // M11.a

  /// Misafire (oturumsuz) açık rotalar: giriş akışı, tanıtım, O5, Keşfet (M1–M3), Vitrin, ilan detayı, esnaf profili.
  static bool guestCanOpen(String loc) =>
      publicRoutes.contains(loc) ||
      loc == locationPermission ||
      loc == intro ||
      loc == showcase ||
      loc == discover ||
      loc.startsWith('$discover/') ||
      loc.startsWith('/ilan/') ||
      loc.startsWith('/isletme/');

  // ---- Müşteri: tam ekran ----
  static String listing(String id) => '/ilan/$id'; // M4
  static String business(String id) => '/isletme/$id'; // M5
  static String checkout(String listingId) => '/odeme/$listingId'; // M6 (+ M6.a kart, doğrulanıyor, M6.c aynı akışta)
  static String order(String id) => '/siparis/$id'; // M7.a
  static String orderPlaced(String id) => '/siparis/$id/alindi'; // M6.b
  static String rateOrder(String id) => '/siparis/$id/puanla'; // M8
  static String report({required String type, required String id}) =>
      '/raporla/$type/$id'; // M9 (type: business|listing|user)
  static const addressNew = '/adres/yeni'; // M11.b
  static String addressEdit(String id) => '/adres/$id/duzenle'; // M11.b
  static const myAnalytics = '/analitigim'; // M11.c

  // ---- Ortak (oturumlu, tam ekran) ----
  static const settings = '/ayarlar'; // Ayarlar (müşteri ve esnaf)

  // ---- Esnaf ----
  static const merchantPrefix = '/esnaf';
  static const merchantRegister = '/esnaf/kayit'; // E1
  static const merchantBranchNew = '/esnaf/sube/yeni'; // E1.a
  static String merchantBranchEdit(String id) => '/esnaf/sube/$id/duzenle'; // E1.a
  static const merchantPending = '/esnaf/onay'; // E2
  // sekmeler (shell)
  static const merchantHome = '/esnaf/ana-sayfa'; // E3
  static const merchantListings = '/esnaf/ana-sayfa/ilanlarim'; // E3.a
  static const merchantOrders = '/esnaf/siparisler'; // E6
  static const merchantDeliver = '/esnaf/teslim'; // E5 (E5.a onay sheet'i bu ekranda)
  static const merchantAnalytics = '/esnaf/analitik'; // E8
  static const merchantBusiness = '/esnaf/isletmem'; // E9
  static const merchantBusinessEdit = '/esnaf/isletme/duzenle'; // E9.a (tam ekran)
  // tam ekran
  static const merchantListingNew = '/esnaf/ilan/yeni'; // E4
  static String merchantListingEdit(String id) => '/esnaf/ilan/$id/duzenle'; // E4
  static const merchantListingPreview = '/esnaf/ilan/onizleme'; // E4.a (extra: taslak)
  static String merchantOrder(String id) => '/esnaf/siparis/$id'; // E6.a
  static String merchantRateCustomer(String orderId) => '/esnaf/siparis/$orderId/puanla'; // E7
  static String merchantDelivered(String orderId) => '/esnaf/teslim/$orderId/tamam'; // E5.b
}
