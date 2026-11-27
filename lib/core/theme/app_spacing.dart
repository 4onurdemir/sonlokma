import 'package:flutter/widgets.dart';

/// Boşluklar (tasarımdaki `gap*`/`mt*`/`pad` sınıfları). Sayfa yan boşluğu 16.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Ekran yan boşluğu.
  static const double page = 16;
  static const EdgeInsets pagePadding = EdgeInsets.symmetric(horizontal: page);

  static const double buttonHeight = 52;
  static const double buttonHeightMd = 44;
  static const double buttonHeightSm = 36;
  static const double inputHeight = 50;
  static const double appBarHeight = 56;
}

/// Köşe yarıçapları.
abstract final class AppRadius {
  static const double xs = 6; // indirim yüzdesi
  static const double badge = 7;
  static const double sm = 10; // chip, küçük buton
  static const double md = 12; // input, segment, snackbar
  static const double button = 14;
  static const double card = 16;
  static const double lg = 20;
  static const double sheet = 28; // sheet üstü, dialog
  static const double pill = 999;

  static BorderRadius all(double r) => BorderRadius.circular(r);
}
