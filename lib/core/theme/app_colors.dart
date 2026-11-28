import 'package:flutter/material.dart';

/// Bir temanın bütün renkleri. İki sabit örnek var: [AppPalette.light] (tasarım
/// `mobil-ekranlar.html` :root ile birebir) ve [AppPalette.dark] (sıcak espresso/kakao).
/// Yeni token: buraya alan + iki palete değer + [AppColors]'a getter.
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.primary,
    required this.heading,
    required this.onHeading,
    required this.secondary,
    required this.accent,
    required this.onPrimary,
    required this.onSecondary,
    required this.onAccent,
    required this.control,
    required this.onControl,
    required this.background,
    required this.surface,
    required this.ink,
    required this.mute,
    required this.line,
    required this.line2,
    required this.placeholder,
    required this.ok,
    required this.warn,
    required this.warnInk,
    required this.err,
    required this.onErr,
    required this.onOk,
    required this.accentSoft,
    required this.secondarySoft,
    required this.primarySoft,
    required this.okSoft,
    required this.warnSoft,
    required this.errSoft,
    required this.muteSoft,
    required this.noteInk,
    required this.okInk,
    required this.warnNoteInk,
    required this.errInk,
    required this.snack,
    required this.snackText,
    required this.scrim,
    required this.user,
    required this.mapInk,
    required this.disabledBg,
    required this.disabledFg,
    required this.segmentBg,
    required this.skeleton,
    required this.skeletonHi,
    required this.chevron,
    required this.checkboxBorder,
    required this.dangerBorder,
    required this.sheetHandle,
    required this.highlightBorder,
    required this.track,
    required this.avatarBg,
    required this.noteDemoBg,
    required this.noteDemoBorder,
    required this.starOff,
    required this.shadow,
    required this.shadowSoft,
    required this.switchTrackOff,
    required this.switchThumbOff,
  });

  final Brightness brightness;
  final Color primary;
  final Color heading;
  final Color onHeading;
  final Color secondary;
  final Color accent;
  final Color onPrimary;
  final Color onSecondary;
  final Color onAccent;
  final Color control;
  final Color onControl;
  final Color background;
  final Color surface;
  final Color ink;
  final Color mute;
  final Color line;
  final Color line2;
  final Color placeholder;
  final Color ok;
  final Color warn;
  final Color warnInk;
  final Color err;
  final Color onErr;
  final Color onOk;
  final Color accentSoft;
  final Color secondarySoft;
  final Color primarySoft;
  final Color okSoft;
  final Color warnSoft;
  final Color errSoft;
  final Color muteSoft;
  final Color noteInk;
  final Color okInk;
  final Color warnNoteInk;
  final Color errInk;
  final Color snack;
  final Color snackText;
  final Color scrim;
  final Color user;
  final Color mapInk;
  final Color disabledBg;
  final Color disabledFg;
  final Color segmentBg;
  final Color skeleton;
  final Color skeletonHi;
  final Color chevron;
  final Color checkboxBorder;
  final Color dangerBorder;
  final Color sheetHandle;
  final Color highlightBorder;
  final Color track;
  final Color avatarBg;
  final Color noteDemoBg;
  final Color noteDemoBorder;
  final Color starOff;
  final Color shadow;
  final Color shadowSoft;
  final Color switchTrackOff;
  final Color switchThumbOff;

  static const light = AppPalette(
    brightness: Brightness.light,
    // Marka
    primary: Color(0xFF4A2419), // espresso: üst bar, başlık, fiyat
    heading: Color(0xFF4A2419), // başlık, fiyat, ikon, seçili kenar (ön plan); koyuda krem
    onHeading: Color(0xFFFFFFFF), // heading dolgulu rozet/sayaç üstü metin
    secondary: Color(0xFFA8693F), // bakır: rozet, bağlantı, ikincil vurgu
    accent: Color(0xFFD69A63), // latte: ana buton
    onPrimary: Color(0xFFFFFFFF),
    onSecondary: Color(0xFFFFFFFF),
    onAccent: Color(0xFF2A1812),
    control: Color(0xFF4A2419), // seçili küçük denetim dolgusu (onay kutusu, anahtar, seçili pin)
    onControl: Color(0xFFFFFFFF),
    // Zemin ve metin
    background: Color(0xFFF8F0E7),
    surface: Color(0xFFFFFAF5),
    ink: Color(0xFF2A1812),
    mute: Color(0xFF7C6256),
    line: Color(0xFFEBDCCD),
    line2: Color(0xFFDCC8B5), // form kenarı, ana hat
    placeholder: Color(0xFFA8968A),
    // Durum
    ok: Color(0xFF3E7D4F),
    warn: Color(0xFFC98A1E),
    warnInk: Color(0xFF8A5A0F),
    err: Color(0xFFB3261E),
    onErr: Color(0xFFFFFFFF), // err/ok dolgulu buton üstü metin
    onOk: Color(0xFFFFFFFF),
    // Yumuşak (açık) zeminler
    accentSoft: Color(0xFFF5E3D0),
    secondarySoft: Color(0xFFF3E3D6),
    primarySoft: Color(0xFFEEDFD6),
    okSoft: Color(0xFFE2EEE3),
    warnSoft: Color(0xFFF8ECD5),
    errSoft: Color(0xFFF8E1DE),
    muteSoft: Color(0xFFEFE4D9),
    // Not kutusu metinleri
    noteInk: Color(0xFF5A3A2A),
    okInk: Color(0xFF2C5A38),
    warnNoteInk: Color(0xFF6A4508),
    errInk: Color(0xFF7E1B15),
    // Diğer
    snack: Color(0xFF3A241C),
    snackText: Color(0xFFFBEFE3),
    scrim: Color(0x802A1812),
    user: Color(0xFF2F6FDE), // haritada kullanıcı noktası
    mapInk: Color(0xFF4A2419), // açık harita karosu üstüne doğrudan çizilen pin/çizgi (iki temada espresso)
    disabledBg: Color(0xFFECE1D6),
    disabledFg: Color(0xFFB3A194),
    segmentBg: Color(0xFFEEE0D2),
    skeleton: Color(0xFFEFE3D6),
    skeletonHi: Color(0xFFF7EEE5),
    chevron: Color(0xFFB09C8F),
    checkboxBorder: Color(0xFF9C8576),
    dangerBorder: Color(0xFFE7C3BE),
    sheetHandle: Color(0xFFCDB8A6),
    highlightBorder: Color(0xFFE6CDB8), // öne çıkan istatistik kartı kenarı
    track: Color(0xFFEDE0D3), // ilerleme/çubuk grafiği boş izi
    avatarBg: Color(0xFFFCEDE3),
    noteDemoBg: Color(0xFFF6E9D9),
    noteDemoBorder: Color(0xFFD6B896),
    starOff: Color(0xFFD8C5B4),
    shadow: Color(0x402A1812), // ColorScheme.shadow
    shadowSoft: Color(0x142A1812), // kart/buton altı hafif gölge
    switchTrackOff: Color(0xFFEADCCE),
    switchThumbOff: Color(0xFF8F7A6C),
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    // Marka
    primary: Color(0xFF3A2219),
    heading: Color(0xFFF2DCC6),
    onHeading: Color(0xFF2A1812),
    secondary: Color(0xFFDDA57A),
    accent: Color(0xFFD69A63),
    onPrimary: Color(0xFFFFF6EC),
    onSecondary: Color(0xFF2A1812),
    onAccent: Color(0xFF2A1812),
    control: Color(0xFFD69A63),
    onControl: Color(0xFF2A1812),
    // Zemin ve metin
    background: Color(0xFF1A120E),
    surface: Color(0xFF241915),
    ink: Color(0xFFF5E9DC),
    mute: Color(0xFFBCA698),
    line: Color(0xFF3A2A22),
    line2: Color(0xFF54402F),
    placeholder: Color(0xFF937E71),
    // Durum
    ok: Color(0xFF74C389),
    warn: Color(0xFFE2AC45),
    warnInk: Color(0xFFF0C778),
    err: Color(0xFFF28B82),
    onErr: Color(0xFF2A1812),
    onOk: Color(0xFF14261A),
    // Yumuşak (açık) zeminler
    accentSoft: Color(0xFF4A3324),
    secondarySoft: Color(0xFF3F2C20),
    primarySoft: Color(0xFF3A2A22),
    okSoft: Color(0xFF1F3326),
    warnSoft: Color(0xFF3D2F14),
    errSoft: Color(0xFF45211E),
    muteSoft: Color(0xFF30241E),
    // Not kutusu metinleri
    noteInk: Color(0xFFE6CDB8),
    okInk: Color(0xFFA9DDB6),
    warnNoteInk: Color(0xFFF2D08A),
    errInk: Color(0xFFF6B3AC),
    // Diğer
    snack: Color(0xFF4D362B),
    snackText: Color(0xFFFBEFE3),
    scrim: Color(0xA60A0604),
    user: Color(0xFF6C9FF2),
    mapInk: Color(0xFF4A2419),
    disabledBg: Color(0xFF2E221C),
    disabledFg: Color(0xFF7A675D),
    segmentBg: Color(0xFF2F221B),
    skeleton: Color(0xFF2C201A),
    skeletonHi: Color(0xFF3A2B23),
    chevron: Color(0xFF7D685C),
    checkboxBorder: Color(0xFF937E71),
    dangerBorder: Color(0xFF6B2F2A),
    sheetHandle: Color(0xFF5A463A),
    highlightBorder: Color(0xFF6B4A33),
    track: Color(0xFF3A2A22),
    avatarBg: Color(0xFF4A3324),
    noteDemoBg: Color(0xFF3A2A1E),
    noteDemoBorder: Color(0xFF6B4F35),
    starOff: Color(0xFF5A463A),
    shadow: Color(0x66000000),
    shadowSoft: Color(0x33000000),
    switchTrackOff: Color(0xFF3A2A22),
    switchThumbOff: Color(0xFF937E71),
  );
}

/// Marka tokenları. Ekranlarda renk sabiti yazma; buradan al.
///
/// Tokenlar etkin paletten okuyan getter'dır (sabit DEĞİL): `const` ifade içinde ya da
/// varsayılan parametre değeri olarak kullanılamaz. Palet [apply] ile değişir; `GunSonuApp`
/// tema kipi/sistem parlaklığı değişince çağırır ve bütün ağacı yeniden çizdirir.
abstract final class AppColors {
  static AppPalette _p = AppPalette.light;

  static AppPalette get palette => _p;
  static Brightness get brightness => _p.brightness;
  static bool get isDark => _p.brightness == Brightness.dark;

  /// Etkin paleti değiştirir; palet gerçekten değiştiyse `true`.
  static bool apply(Brightness brightness) {
    final next = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
    if (identical(next, _p)) return false;
    _p = next;
    return true;
  }


  // Marka
  static Color get primary => _p.primary;
  static Color get heading => _p.heading;
  static Color get onHeading => _p.onHeading;
  static Color get secondary => _p.secondary;
  static Color get accent => _p.accent;
  static Color get onPrimary => _p.onPrimary;
  static Color get onSecondary => _p.onSecondary;
  static Color get onAccent => _p.onAccent;
  static Color get control => _p.control;
  static Color get onControl => _p.onControl;

  // Zemin ve metin
  static Color get background => _p.background;
  static Color get surface => _p.surface;
  static Color get ink => _p.ink;
  static Color get mute => _p.mute;
  static Color get line => _p.line;
  static Color get line2 => _p.line2;
  static Color get placeholder => _p.placeholder;

  // Durum
  static Color get ok => _p.ok;
  static Color get warn => _p.warn;
  static Color get warnInk => _p.warnInk;
  static Color get err => _p.err;
  static Color get onErr => _p.onErr;
  static Color get onOk => _p.onOk;

  // Yumuşak (açık) zeminler
  static Color get accentSoft => _p.accentSoft;
  static Color get secondarySoft => _p.secondarySoft;
  static Color get primarySoft => _p.primarySoft;
  static Color get okSoft => _p.okSoft;
  static Color get warnSoft => _p.warnSoft;
  static Color get errSoft => _p.errSoft;
  static Color get muteSoft => _p.muteSoft;

  // Not kutusu metinleri
  static Color get noteInk => _p.noteInk;
  static Color get okInk => _p.okInk;
  static Color get warnNoteInk => _p.warnNoteInk;
  static Color get errInk => _p.errInk;

  // Diğer
  static Color get snack => _p.snack;
  static Color get snackText => _p.snackText;
  static Color get scrim => _p.scrim;
  static Color get user => _p.user;
  static Color get mapInk => _p.mapInk;
  static Color get disabledBg => _p.disabledBg;
  static Color get disabledFg => _p.disabledFg;
  static Color get segmentBg => _p.segmentBg;
  static Color get skeleton => _p.skeleton;
  static Color get skeletonHi => _p.skeletonHi;
  static Color get chevron => _p.chevron;
  static Color get checkboxBorder => _p.checkboxBorder;
  static Color get dangerBorder => _p.dangerBorder;
  static Color get sheetHandle => _p.sheetHandle;
  static Color get highlightBorder => _p.highlightBorder;
  static Color get track => _p.track;
  static Color get avatarBg => _p.avatarBg;
  static Color get noteDemoBg => _p.noteDemoBg;
  static Color get noteDemoBorder => _p.noteDemoBorder;
  static Color get starOff => _p.starOff;
  static Color get shadow => _p.shadow;
  static Color get shadowSoft => _p.shadowSoft;
  static Color get switchTrackOff => _p.switchTrackOff;
  static Color get switchThumbOff => _p.switchThumbOff;
}
