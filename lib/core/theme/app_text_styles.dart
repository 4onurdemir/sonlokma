import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Yazı stilleri. Başlık: Bricolage Grotesque (700–800), metin: Manrope (400–800).
/// Fontlar `assets/fonts` altında gömülü (internetsiz demo).
abstract final class AppFonts {
  static const display = 'Bricolage';
  static const text = 'Manrope';
}

abstract final class AppTextStyles {
  // Başlıklar (tasarım .hd1/.hd2/.hd3)
  static const display = TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 42,
    height: 1.05,
    letterSpacing: -0.8,
    color: AppColors.primary,
  );
  static const h1 = TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 28,
    height: 1.08,
    letterSpacing: -0.56,
    color: AppColors.primary,
  );
  static const h2 = TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    height: 1.12,
    letterSpacing: -0.33,
    color: AppColors.primary,
  );
  static const h3 = TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w700,
    fontSize: 17,
    height: 1.2,
    color: AppColors.primary,
  );

  /// Üst çubuk başlığı (.ab h1).
  static const appBar = TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    letterSpacing: -0.2,
    color: AppColors.primary,
  );

  /// Koyu sekme başlığı (.tabhead h1).
  static const tabHead = TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 28,
    height: 1.1,
    letterSpacing: -0.56,
    color: AppColors.onPrimary,
  );

  // Metin
  static const bodyLg = TextStyle(fontFamily: AppFonts.text, fontSize: 15, height: 1.45, color: AppColors.ink);
  static const body = TextStyle(fontFamily: AppFonts.text, fontSize: 14, height: 1.45, color: AppColors.ink);
  static const bodyMute = TextStyle(fontFamily: AppFonts.text, fontSize: 14, height: 1.45, color: AppColors.mute);
  static const small = TextStyle(fontFamily: AppFonts.text, fontSize: 13, height: 1.45, color: AppColors.ink);
  static const caption = TextStyle(fontFamily: AppFonts.text, fontSize: 12, height: 1.4, color: AppColors.mute);
  static const tiny = TextStyle(fontFamily: AppFonts.text, fontSize: 11, height: 1.3, color: AppColors.mute);

  /// Form etiketi (.fl .lb).
  static const label = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// Küçük büyük harf bölüm başlığı (.ovl).
  static const overline = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.88,
    color: AppColors.mute,
  );

  /// Bağlantı (.lnk).
  static const link = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 13,
    fontWeight: FontWeight.w800,
    color: AppColors.secondary,
  );
  static const button = TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 15,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.1,
  );

  // Fiyat
  static const priceNew = TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 18,
    letterSpacing: -0.18,
    color: AppColors.primary,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const priceOld = TextStyle(
    fontFamily: AppFonts.text,
    fontWeight: FontWeight.w600,
    fontSize: 12,
    color: AppColors.mute,
    decoration: TextDecoration.lineThrough,
    decorationColor: AppColors.mute,
  );
}
