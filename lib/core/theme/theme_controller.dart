import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tema tercihi: sistem / açık / koyu. Ayarlar ekranı `set` çağırır; `GunSonuApp` izler.
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  Future<void> set(ThemeMode mode) async {
    state = mode;
  }
}
