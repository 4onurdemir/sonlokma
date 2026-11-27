/// Derleme anı ayarları (`--dart-define`).
///
/// ```
/// flutter run --dart-define=MOCK=true
/// flutter run --dart-define=API_BASE=http://10.0.2.2:8000
/// ```
abstract final class AppEnv {
  /// `true` → bütün repository'ler mock (sahte, bellekte) uygulamayı kullanır.
  static const bool useMock = bool.fromEnvironment('MOCK');

  static const String _rawApiBase = String.fromEnvironment('API_BASE', defaultValue: 'https://sonlokma-backend.test');

  /// Uygulama API taban adresi. `API_BASE` kök alan adı (ör. `https://gunsonu.onurdemir.dev`)
  /// ya da `/api/v1/app` ile biten tam adres olabilir.
  static String get apiBase {
    final base = _rawApiBase.endsWith('/') ? _rawApiBase.substring(0, _rawApiBase.length - 1) : _rawApiBase;
    return base.endsWith('/api/v1/app') ? base : '$base/api/v1/app';
  }

  static const String supportEmail = 'gunsonu@onurdemir.dev';
}
