import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Kod kutularının altındaki kırmızı hata satırı.
class CodeErrorText extends StatelessWidget {
  const CodeErrorText(this.error, {super.key});
  final String? error;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 150),
      child: error == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_rounded, size: 16, color: AppColors.err),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      error!,
                      style: const TextStyle(color: AppColors.err, fontWeight: FontWeight.w600, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
