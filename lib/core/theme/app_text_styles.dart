import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Yazı stilleri. Başlık: Bricolage Grotesque (700–800), metin: Manrope (400–800).
/// Fontlar `assets/fonts` altında gömülü (internetsiz demo).
/// Renk taşıyan stiller getter'dır (renk etkin paletten); `const` içinde kullanılamaz.
abstract final class AppFonts {
  static const display = 'Bricolage';
  static const text = 'Manrope';
}

abstract final class AppTextStyles {
  // Başlıklar (tasarım .hd1/.hd2/.hd3)
  static TextStyle get display => TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 42,
    height: 1.05,
    letterSpacing: -0.8,
    color: AppColors.heading,
  );
  static TextStyle get h1 => TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 28,
    height: 1.08,
    letterSpacing: -0.56,
    color: AppColors.heading,
  );
  static TextStyle get h2 => TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    height: 1.12,
    letterSpacing: -0.33,
    color: AppColors.heading,
  );
  static TextStyle get h3 => TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w700,
    fontSize: 17,
    height: 1.2,
    color: AppColors.heading,
  );

  /// Üst çubuk başlığı (.ab h1).
  static TextStyle get appBar => TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    letterSpacing: -0.2,
    color: AppColors.heading,
  );

  /// Koyu sekme başlığı (.tabhead h1).
  static TextStyle get tabHead => TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 28,
    height: 1.1,
    letterSpacing: -0.56,
    color: AppColors.onPrimary,
  );

  // Metin
  static TextStyle get bodyLg => TextStyle(fontFamily: AppFonts.text, fontSize: 15, height: 1.45, color: AppColors.ink);
  static TextStyle get body => TextStyle(fontFamily: AppFonts.text, fontSize: 14, height: 1.45, color: AppColors.ink);
  static TextStyle get bodyMute => TextStyle(fontFamily: AppFonts.text, fontSize: 14, height: 1.45, color: AppColors.mute);
  static TextStyle get small => TextStyle(fontFamily: AppFonts.text, fontSize: 13, height: 1.45, color: AppColors.ink);
  static TextStyle get caption => TextStyle(fontFamily: AppFonts.text, fontSize: 12, height: 1.4, color: AppColors.mute);
  static TextStyle get tiny => TextStyle(fontFamily: AppFonts.text, fontSize: 11, height: 1.3, color: AppColors.mute);

  /// Form etiketi (.fl .lb).
  static TextStyle get label => TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  /// Küçük büyük harf bölüm başlığı (.ovl).
  static TextStyle get overline => TextStyle(
    fontFamily: AppFonts.text,
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.88,
    color: AppColors.mute,
  );

  /// Bağlantı (.lnk).
  static TextStyle get link => TextStyle(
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
  static TextStyle get priceNew => TextStyle(
    fontFamily: AppFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: 18,
    letterSpacing: -0.18,
    color: AppColors.heading,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  static TextStyle get priceOld => TextStyle(
    fontFamily: AppFonts.text,
    fontWeight: FontWeight.w600,
    fontSize: 12,
    color: AppColors.mute,
    decoration: TextDecoration.lineThrough,
    decorationColor: AppColors.mute,
  );
}
