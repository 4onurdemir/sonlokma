/// Derleme anı ayarları (`--dart-define`). Uygulamanın bütün dış adresleri burada; başka dosyaya URL yazma.
///
/// ```
/// flutter run --dart-define=MOCK=true
/// flutter run --dart-define=API_BASE=http://10.0.2.2:8000
/// flutter run --dart-define=API_BASE=... --dart-define=UPDATE_URL=https://ornek.dev/downloads/version.json
/// ```
abstract final class AppEnv {
  /// `true` → bütün repository'ler mock (sahte, bellekte) uygulamayı kullanır.
  static const bool useMock = bool.fromEnvironment('MOCK');

  static const String _rawApiBase = String.fromEnvironment('API_BASE', defaultValue: 'https://sondilim.com');
  static const String _apiSuffix = '/api/v1/app';

  /// Uygulama API taban adresi. `API_BASE` verilmezse canlı (`https://sondilim.com`); kök alan adı
  /// ya da `/api/v1/app` ile biten tam adres olabilir.
  static String get apiBase {
    final base = _rawApiBase.endsWith('/') ? _rawApiBase.substring(0, _rawApiBase.length - 1) : _rawApiBase;
    return base.endsWith(_apiSuffix) ? base : '$base$_apiSuffix';
  }

  static const String _rawUpdateUrl = String.fromEnvironment('UPDATE_URL');

  /// Uygulama içi güncellemenin okuduğu `version.json`. `UPDATE_URL` verilmezse API kökünden türetilir
  /// (canlıda `https://sondilim.com/downloads/version.json`).
  static String get updateUrl => resolveUpdateUrl(_rawUpdateUrl, apiBase);

  /// `<API kökü>/downloads/version.json` ([override] doluysa o).
  static String resolveUpdateUrl(String override, String apiBase) {
    if (override.isNotEmpty) return override;
    return '${_root(apiBase)}/downloads/version.json';
  }

  /// Herkese açık iş kuralları (komisyon, iptal penceresi, en uzun teslim aralığı). Uç `/api/v1/app` altında
  /// değil, kökte: `<API kökü>/api/v1/settings/gun_sonu` (sözleşme "Adres ve kimlik").
  static String get businessRulesUrl => resolveBusinessRulesUrl(apiBase);

  static String resolveBusinessRulesUrl(String apiBase) => '${_root(apiBase)}/api/v1/settings/gun_sonu';

  static String _root(String apiBase) =>
      apiBase.endsWith(_apiSuffix) ? apiBase.substring(0, apiBase.length - _apiSuffix.length) : apiBase;

  /// Harita karoları (flutter_map `urlTemplate`).
  static const String osmTileUrl = String.fromEnvironment(
    'OSM_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// Koordinattan adres (reverse geocoding) servisi; uç: `$nominatimBase/reverse`.
  static const String nominatimBase = String.fromEnvironment(
    'NOMINATIM_BASE',
    defaultValue: 'https://nominatim.openstreetmap.org',
  );

  static const String supportEmail = String.fromEnvironment('SUPPORT_EMAIL', defaultValue: 'gunsonu@onurdemir.dev');
}
