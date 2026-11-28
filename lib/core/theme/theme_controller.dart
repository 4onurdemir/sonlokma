import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Tema tercihinin kalıcı deposu (güvenli depoda tek anahtar). Testte sahtesi verilir.
class ThemeModeStorage {
  ThemeModeStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'theme_mode';

  /// Yalnız kayıtlı "dark" koyu açar. Kayıt yoksa, depo okunamazsa ya da eski sürümden "system" kaldıysa
  /// `ThemeMode.light`: uygulama telefonun koyu modunu izlemez.
  Future<ThemeMode> read() async {
    try {
      return await _storage.read(key: _key) == ThemeMode.dark.name ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      return ThemeMode.light;
    }
  }

  Future<void> write(ThemeMode mode) async {
    try {
      await _storage.write(key: _key, value: mode.name);
    } catch (_) {
      // Depo yazılamadıysa tercih bu oturumda geçerli kalır.
    }
  }
}

final themeModeStorageProvider = Provider<ThemeModeStorage>((ref) => ThemeModeStorage());

/// Açılışta diskten okunan tercih. `main` ilk kareden önce okur ve `overrideWithValue` ile verir
/// (açılışta açık → koyu yanıp sönme olmasın).
final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.light);

/// Kipin parlaklığı. Sistem kipi kullanılmaz: koyu dışındaki her değer açıktır.
Brightness themeBrightness(ThemeMode mode) => mode == ThemeMode.dark ? Brightness.dark : Brightness.light;

/// Tema tercihi: açık (varsayılan) / koyu. Ayarlar ekranı `set` çağırır; `GunSonuApp` izler.
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(initialThemeModeProvider);

  Future<void> set(ThemeMode mode) async {
    if (mode == state) return;
    state = mode;
    await ref.read(themeModeStorageProvider).write(mode);
  }

  /// Kayıtlı tercihi yeniden okur (açılışta `main` okuyamadıysa ya da testte).
  Future<void> load() async {
    state = await ref.read(themeModeStorageProvider).read();
  }
}
