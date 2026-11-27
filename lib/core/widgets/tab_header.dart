import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Koyu kahve sekme başlığı (.tabhead): sekme kök ekranlarının üstü (Siparişlerim, Vitrin, Profil…).
/// Durum çubuğunu da kahveye boyar.
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, this.subtitle, this.bottom, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? bottom;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Container(
        color: AppColors.primary,
        padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 6, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: AppTextStyles.tabHead)),
                ?trailing,
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: .78))),
            ],
            if (bottom != null) ...[const SizedBox(height: 12), bottom!],
          ],
        ),
      ),
    );
  }
}
