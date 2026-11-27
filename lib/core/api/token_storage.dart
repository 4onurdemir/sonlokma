import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Sanctum token'ı ve küçük kalıcı bayraklar (güvenli depoda).
/// Token bellekte de tutulur; interceptor her istekte diske gitmez.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _tokenKey = 'auth_token';

  String? _token;
  bool _loaded = false;

  String? get token => _token;

  Future<String?> read() async {
    if (!_loaded) {
      try {
        _token = await _storage.read(key: _tokenKey);
      } catch (_) {
        _token = null; // bozuk anahtar deposu: oturumsuz başla
      }
      _loaded = true;
    }
    return _token;
  }

  Future<void> save(String token) async {
    _token = token;
    _loaded = true;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clear() async {
    _token = null;
    _loaded = true;
    await _storage.delete(key: _tokenKey);
  }

  // Basit bayraklar (ör. konum izni soruldu mu).
  Future<bool> readFlag(String key) async {
    try {
      return (await _storage.read(key: key)) == '1';
    } catch (_) {
      return false;
    }
  }

  Future<void> writeFlag(String key, bool value) =>
      value ? _storage.write(key: key, value: '1') : _storage.delete(key: key);
}
