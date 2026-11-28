import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Onay dialogu (.dlg): ortada başlık + metin, sağ altta metin butonları.
/// `true` → onaylandı.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = 'Tamam',
  String cancelLabel = 'Vazgeç',
  bool danger = false,
  IconData? icon,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: icon == null
          ? null
          : Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: danger ? AppColors.errSoft : AppColors.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: danger ? AppColors.err : AppColors.heading),
            ),
      title: Text(title, textAlign: TextAlign.center),
      content: message == null ? null : Text(message, textAlign: TextAlign.center),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: AppColors.heading),
          child: Text(cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: danger ? AppColors.err : AppColors.heading),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
