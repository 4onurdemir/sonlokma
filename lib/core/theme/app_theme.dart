import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

export 'app_colors.dart';
export 'app_spacing.dart';
export 'app_text_styles.dart';

/// Material 3, açık + koyu tema. Bileşen temaları tasarım tokenlarına bağlıdır; ekranlar
/// çoğunlukla `core/widgets` altındaki hazır bileşenleri kullanır. İki tema tek [_build]'den
/// çıkar; renkler o parlaklığın paletinden ([AppPalette]) gelir.
abstract final class AppTheme {
  static ThemeData light() => _withPalette(Brightness.light);
  static ThemeData dark() => _withPalette(Brightness.dark);

  /// Sistem çubukları: durum çubuğu saydam, ikonlar temaya göre; alt gezinme çubuğu yüzey rengi.
  /// Koyu üst barlı ekranlar (TabHeader, Keşfet) kendi `AnnotatedRegion`'ıyla açık ikon ister.
  static SystemUiOverlayStyle overlayStyle(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final icons = dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: brightness,
      systemNavigationBarColor: (dark ? AppPalette.dark : AppPalette.light).surface,
      systemNavigationBarIconBrightness: icons,
    );
  }

  /// [AppColors] ve [AppTextStyles] etkin paleti okur: temayı üretirken istenen palete geçilir,
  /// sonra etkin palete dönülür (iki tema da uygulama açılışında birlikte üretilir).
  static ThemeData _withPalette(Brightness brightness) {
    final active = AppColors.brightness;
    AppColors.apply(brightness);
    try {
      return _build(brightness);
    } finally {
      AppColors.apply(active);
    }
  }

  static ThemeData _build(Brightness brightness) {
    // Tembel çözülen (WidgetStateProperty) renkler burada yakalanır; kapanış etkin paleti okumasın.
    final control = AppColors.control;
    final onControl = AppColors.onControl;
    final surface = AppColors.surface;
    final placeholder = AppColors.placeholder;
    final switchTrackOff = AppColors.switchTrackOff;
    final switchThumbOff = AppColors.switchThumbOff;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: control,
      onPrimary: onControl,
      primaryContainer: AppColors.accentSoft,
      onPrimaryContainer: AppColors.heading,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: AppColors.secondarySoft,
      onSecondaryContainer: AppColors.noteInk,
      tertiary: AppColors.accent,
      onTertiary: AppColors.onAccent,
      error: AppColors.err,
      onError: AppColors.onErr,
      errorContainer: AppColors.errSoft,
      onErrorContainer: AppColors.errInk,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.mute,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.background,
      surfaceContainerHigh: AppColors.muteSoft,
      surfaceContainerHighest: AppColors.segmentBg,
      outline: AppColors.line2,
      outlineVariant: AppColors.line,
      inverseSurface: AppColors.snack,
      onInverseSurface: AppColors.snackText,
      inversePrimary: AppColors.accent,
      scrim: AppColors.scrim,
      shadow: AppColors.shadow,
    );

    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: c, width: w),
    );

    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button));

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppFonts.text,
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: InkSparkle.splashFactory,
      textTheme: TextTheme(
        displayLarge: AppTextStyles.display,
        headlineLarge: AppTextStyles.h1,
        headlineMedium: AppTextStyles.h2,
        headlineSmall: AppTextStyles.h3,
        titleLarge: AppTextStyles.appBar,
        titleMedium: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.ink),
        titleSmall: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.ink),
        bodyLarge: AppTextStyles.bodyLg,
        bodyMedium: AppTextStyles.body,
        bodySmall: AppTextStyles.caption,
        labelLarge: AppTextStyles.button,
        labelMedium: AppTextStyles.label,
        labelSmall: AppTextStyles.overline,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: AppSpacing.appBarHeight,
        titleTextStyle: AppTextStyles.appBar,
        systemOverlayStyle: overlayStyle(brightness),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          disabledBackgroundColor: AppColors.disabledBg,
          disabledForegroundColor: AppColors.disabledFg,
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          shape: buttonShape,
          textStyle: AppTextStyles.button,
          elevation: 0,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          shape: buttonShape,
          textStyle: AppTextStyles.button,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.heading,
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          side: BorderSide(color: AppColors.line2, width: 1.5),
          shape: buttonShape,
          textStyle: AppTextStyles.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.secondary, textStyle: AppTextStyles.link),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.ink, minimumSize: const Size(42, 42)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: TextStyle(color: AppColors.placeholder, fontWeight: FontWeight.w500, fontSize: 15),
        prefixIconColor: AppColors.mute,
        suffixIconColor: AppColors.mute,
        errorStyle: TextStyle(color: AppColors.err, fontWeight: FontWeight.w600, fontSize: 12),
        errorMaxLines: 3,
        border: border(AppColors.line2, 1.5),
        enabledBorder: border(AppColors.line2, 1.5),
        focusedBorder: border(AppColors.heading, 2),
        errorBorder: border(AppColors.err, 2),
        focusedErrorBorder: border(AppColors.err, 2),
        disabledBorder: border(AppColors.line, 1.5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.heading,
        selectionColor: AppColors.accentSoft,
        selectionHandleColor: AppColors.heading,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: AppColors.checkboxBorder, width: 2),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? control : surface,
        ),
        checkColor: WidgetStatePropertyAll(onControl),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStatePropertyAll(control)),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? control : switchTrackOff,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? control : placeholder,
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? onControl : switchThumbOff,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.accent,
        circularTrackColor: AppColors.accentSoft,
        linearTrackColor: AppColors.accentSoft,
      ),
      dividerTheme: DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: AppColors.line),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.accentSoft,
        side: BorderSide(color: AppColors.line2, width: 1.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
        labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
        showCheckmark: false,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.snack,
        contentTextStyle: TextStyle(
          fontFamily: AppFonts.text,
          color: AppColors.snackText,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: AppColors.accent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: AppColors.scrim,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        barrierColor: AppColors.scrim,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sheet)),
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.display,
          fontWeight: FontWeight.w700,
          fontSize: 21,
          color: AppColors.heading,
        ),
        contentTextStyle: AppTextStyles.bodyMute,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.heading,
        unselectedLabelColor: AppColors.mute,
        indicatorColor: AppColors.heading,
        dividerColor: AppColors.line,
        labelStyle: const TextStyle(fontFamily: AppFonts.text, fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(fontFamily: AppFonts.text, fontWeight: FontWeight.w700, fontSize: 13),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}
