import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_badge.dart';

/// Henüz yazılmamış ekranlar için yer tutucu. Rota tanımlı; ekranı yazan ajan bu widget'ı
/// kendi içeriğiyle değiştirir (dosya ve sınıf adı aynı kalır).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.code,
    required this.title,
    this.description,
    this.showAppBar = true,
    this.actions = const [],
  });

  final String code;
  final String title;
  final String? description;
  final bool showAppBar;

  /// Geliştirme kolaylığı: sonraki ekranlara geçiş butonları.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final body = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBadge(code, variant: BadgeVariant.primary, big: true),
            const SizedBox(height: 12),
            Text(title, style: AppTextStyles.h2, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              description ?? 'Bu ekran henüz yazılmadı.',
              style: AppTextStyles.bodyMute,
              textAlign: TextAlign.center,
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 20),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: actions),
            ],
          ],
        ),
      ),
    );
    if (!showAppBar) return SafeArea(child: body);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: body,
    );
  }
}
