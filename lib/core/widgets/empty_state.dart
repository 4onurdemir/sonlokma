import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'illustration_icon.dart';

/// Boş durum: ikon + başlık + açıklama + (isteğe bağlı) butonlar.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.actions = const [],
    this.compact = false,
  });

  final String title;
  final String? message;
  final IconData icon;
  final List<Widget> actions;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IllustrationIcon(icon, size: compact ? 72 : 96),
            const SizedBox(height: 20),
            Text(title, style: AppTextStyles.h2, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!, style: AppTextStyles.bodyMute, textAlign: TextAlign.center),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 20),
              for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(height: 8), actions[i]],
            ],
          ],
        ),
      ),
    );
  }
}
