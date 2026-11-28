import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tasarım .btn varyantları.
enum AppButtonVariant {
  /// Latte zemin (ana eylem: Satın al, Giriş yap).
  primary,

  /// Bakır zemin, beyaz yazı (.btn.sc).
  secondary,

  /// Kenarlıklı, şeffaf (.btn.ol).
  outline,

  /// Açık latte zemin (.btn.tn).
  tonal,

  /// Yalnız metin (.btn.tx).
  text,

  /// Kırmızı metin + kenar (.btn.dg).
  danger,

  /// Yeşil zemin (.btn.ok).
  success,
}

enum AppButtonSize { large, medium, small }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  /// Kısayollar
  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.size = AppButtonSize.large,
    this.expand = true,
  }) : variant = AppButtonVariant.secondary;
  const AppButton.outline({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.size = AppButtonSize.large,
    this.expand = true,
  }) : variant = AppButtonVariant.outline;
  const AppButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.size = AppButtonSize.medium,
    this.expand = true,
  }) : variant = AppButtonVariant.text;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (variant) {
      AppButtonVariant.primary => (AppColors.accent, AppColors.onAccent, null),
      AppButtonVariant.secondary => (AppColors.secondary, AppColors.onSecondary, null),
      AppButtonVariant.outline => (Colors.transparent, AppColors.heading, AppColors.line2),
      AppButtonVariant.tonal => (AppColors.accentSoft, AppColors.heading, null),
      AppButtonVariant.text => (Colors.transparent, AppColors.heading, null),
      AppButtonVariant.danger => (Colors.transparent, AppColors.err, AppColors.dangerBorder),
      AppButtonVariant.success => (AppColors.ok, AppColors.onOk, null),
    };
    final (height, radius, fontSize, iconSize, hPad) = switch (size) {
      AppButtonSize.large => (
        variant == AppButtonVariant.text ? 44.0 : AppSpacing.buttonHeight,
        AppRadius.button,
        15.0,
        20.0,
        20.0,
      ),
      AppButtonSize.medium => (AppSpacing.buttonHeightMd, AppRadius.md, 14.0, 20.0, 16.0),
      AppButtonSize.small => (AppSpacing.buttonHeightSm, AppRadius.sm, 13.0, 18.0, 14.0),
    };

    final disabled = onPressed == null && !loading;
    final effBg = disabled && bg != Colors.transparent ? AppColors.disabledBg : bg;
    final effFg = disabled ? AppColors.disabledFg : fg;

    final child = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.6, color: fg, backgroundColor: Colors.transparent),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: iconSize), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis, maxLines: 1)),
            ],
          );

    final button = TextButton(
      onPressed: loading ? () {} : onPressed,
      style: TextButton.styleFrom(
        backgroundColor: effBg,
        foregroundColor: effFg,
        disabledForegroundColor: effFg,
        overlayColor: fg,
        minimumSize: Size(expand ? double.infinity : 0, height),
        fixedSize: expand ? Size.fromHeight(height) : null,
        padding: EdgeInsets.symmetric(horizontal: hPad),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: border == null ? BorderSide.none : BorderSide(color: border, width: 1.5),
        ),
        textStyle: AppTextStyles.button.copyWith(fontSize: fontSize),
      ),
      child: child,
    );
    return Semantics(button: true, enabled: !disabled, child: button);
  }
}
