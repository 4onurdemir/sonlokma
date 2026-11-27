import 'package:flutter/material.dart';

/// Marka tokenları (tasarım `mobil-ekranlar.html` :root ile birebir). Ekranlarda renk
/// sabiti yazma; buradan al.
abstract final class AppColors {
  // Marka
  static const primary = Color(0xFF4A2419); // espresso: üst bar, başlık, fiyat
  static const secondary = Color(0xFFA8693F); // bakır: rozet, bağlantı, ikincil vurgu
  static const accent = Color(0xFFD69A63); // latte: ana buton
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSecondary = Color(0xFFFFFFFF);
  static const onAccent = Color(0xFF2A1812);

  // Zemin ve metin
  static const background = Color(0xFFF8F0E7);
  static const surface = Color(0xFFFFFAF5);
  static const ink = Color(0xFF2A1812);
  static const mute = Color(0xFF7C6256);
  static const line = Color(0xFFEBDCCD);
  static const line2 = Color(0xFFDCC8B5); // form kenarı, ana hat
  static const placeholder = Color(0xFFA8968A);

  // Durum
  static const ok = Color(0xFF3E7D4F);
  static const warn = Color(0xFFC98A1E);
  static const warnInk = Color(0xFF8A5A0F);
  static const err = Color(0xFFB3261E);

  // Yumuşak (açık) zeminler
  static const accentSoft = Color(0xFFF5E3D0);
  static const secondarySoft = Color(0xFFF3E3D6);
  static const primarySoft = Color(0xFFEEDFD6);
  static const okSoft = Color(0xFFE2EEE3);
  static const warnSoft = Color(0xFFF8ECD5);
  static const errSoft = Color(0xFFF8E1DE);
  static const muteSoft = Color(0xFFEFE4D9);

  // Not kutusu metinleri
  static const noteInk = Color(0xFF5A3A2A);
  static const okInk = Color(0xFF2C5A38);
  static const warnNoteInk = Color(0xFF6A4508);
  static const errInk = Color(0xFF7E1B15);

  // Diğer
  static const snack = Color(0xFF3A241C);
  static const snackText = Color(0xFFFBEFE3);
  static const scrim = Color(0x802A1812);
  static const user = Color(0xFF2F6FDE); // haritada kullanıcı noktası
  static const disabledBg = Color(0xFFECE1D6);
  static const disabledFg = Color(0xFFB3A194);
  static const segmentBg = Color(0xFFEEE0D2);
  static const skeleton = Color(0xFFEFE3D6);
  static const skeletonHi = Color(0xFFF7EEE5);
  static const chevron = Color(0xFFB09C8F);
  static const checkboxBorder = Color(0xFF9C8576);
  static const dangerBorder = Color(0xFFE7C3BE);
  static const sheetHandle = Color(0xFFCDB8A6);
}
