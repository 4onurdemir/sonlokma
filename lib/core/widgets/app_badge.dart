import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tasarım .bdg varyantları.
enum BadgeVariant { secondary, light, ok, warn, error, accent, mute, primary, okFilled }

class AppBadge extends StatelessWidget {
  const AppBadge(this.label, {super.key, this.variant = BadgeVariant.secondary, this.icon, this.big = false});

  final String label;
  final BadgeVariant variant;
  final IconData? icon;
  final bool big;

  /// Sipariş durumu değerinden rozet rengi (sözlük §2).
  factory AppBadge.orderStatus(String value, String label, {Key? key}) => AppBadge(
    label,
    key: key,
    variant: switch (value) {
      'paid' => BadgeVariant.warn,
      'delivered' => BadgeVariant.ok,
      'no_show' || 'cancelled' => BadgeVariant.mute,
      'disputed' => BadgeVariant.error,
      'refunded' => BadgeVariant.accent,
      _ => BadgeVariant.mute,
    },
  );

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (variant) {
      BadgeVariant.secondary => (AppColors.secondary, AppColors.onSecondary),
      BadgeVariant.light => (AppColors.surface, AppColors.ink),
      BadgeVariant.ok => (AppColors.okSoft, AppColors.ok),
      BadgeVariant.warn => (AppColors.warnSoft, AppColors.warnInk),
      BadgeVariant.error => (AppColors.errSoft, AppColors.err),
      BadgeVariant.accent => (AppColors.accentSoft, AppColors.heading),
      BadgeVariant.mute => (AppColors.muteSoft, AppColors.mute),
      BadgeVariant.primary => (AppColors.heading, AppColors.onHeading),
      BadgeVariant.okFilled => (AppColors.ok, AppColors.onOk),
    };
    return Container(
      height: big ? 26 : 22,
      padding: EdgeInsets.symmetric(horizontal: big ? 10 : 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(big ? 8 : AppRadius.badge)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Text(
            label,
            style: TextStyle(color: fg, fontSize: big ? 12 : 11, fontWeight: FontWeight.w800, letterSpacing: 0.1),
          ),
        ],
      ),
    );
  }
}
