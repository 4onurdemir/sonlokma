import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum NoteVariant { info, ok, warn, error, demo }

/// Tasarım .note: renkli bilgi kutusu (form üstü hata, ipucu, demo notu).
class NoteBox extends StatelessWidget {
  const NoteBox({super.key, required this.text, this.title, this.icon, this.variant = NoteVariant.info});

  final String text;
  final String? title;
  final IconData? icon;
  final NoteVariant variant;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, iconColor, defIcon) = switch (variant) {
      NoteVariant.info => (AppColors.secondarySoft, AppColors.noteInk, AppColors.secondary, Icons.info_outline_rounded),
      NoteVariant.ok => (AppColors.okSoft, AppColors.okInk, AppColors.ok, Icons.check_circle_rounded),
      NoteVariant.warn => (AppColors.warnSoft, AppColors.warnNoteInk, AppColors.warn, Icons.warning_rounded),
      NoteVariant.error => (AppColors.errSoft, AppColors.errInk, AppColors.err, Icons.error_rounded),
      NoteVariant.demo => (const Color(0xFFF6E9D9), AppColors.noteInk, AppColors.secondary, Icons.science_outlined),
    };
    final style = TextStyle(fontSize: 12.5, height: 1.5, color: fg);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: variant == NoteVariant.demo ? Border.all(color: const Color(0xFFD6B896)) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? defIcon, size: 19, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (title != null)
                    TextSpan(
                      text: '$title\n',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  TextSpan(text: text),
                ],
              ),
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}
