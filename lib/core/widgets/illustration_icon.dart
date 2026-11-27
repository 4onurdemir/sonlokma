import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum IllustrationVariant { accent, ok, error, warn }

/// Tasarım .illu: 96×96, 30 köşe, yumuşak zemin üstünde büyük ikon (O2.a, O4, O6, boş durumlar).
class IllustrationIcon extends StatelessWidget {
  const IllustrationIcon(this.icon, {super.key, this.variant = IllustrationVariant.accent, this.size = 96});

  final IconData icon;
  final IllustrationVariant variant;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (variant) {
      IllustrationVariant.accent => (AppColors.accentSoft, AppColors.primary),
      IllustrationVariant.ok => (AppColors.okSoft, AppColors.ok),
      IllustrationVariant.error => (AppColors.errSoft, AppColors.err),
      IllustrationVariant.warn => (AppColors.warnSoft, AppColors.warn),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.3125)),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.48, color: fg),
    );
  }
}
