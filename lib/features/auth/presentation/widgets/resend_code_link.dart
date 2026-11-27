import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';

/// "Kod gelmedi mi? Tekrar gönder (0:45)". Sayım bitince aktifleşir.
/// [onResend] yeni bekleme süresini (sn) döndürür; `null` → 60.
class ResendCodeLink extends StatefulWidget {
  const ResendCodeLink({super.key, required this.onResend, this.initialSeconds = 60, this.enabled = true});

  final Future<int?> Function() onResend;
  final int initialSeconds;
  final bool enabled;

  @override
  State<ResendCodeLink> createState() => ResendCodeLinkState();
}

class ResendCodeLinkState extends State<ResendCodeLink> {
  Timer? _timer;
  late int _left = widget.initialSeconds;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _start(widget.initialSeconds);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Dışarıdan sayımı yeniden başlat (ör. 429 `retry_after`).
  void restart(int seconds) => _start(seconds);

  void _start(int seconds) {
    _timer?.cancel();
    setState(() => _left = seconds);
    if (seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      final next = await widget.onResend();
      if (mounted) _start(next ?? 60);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canResend = _left <= 0 && !_sending && widget.enabled;
    final label = _left > 0 ? 'Tekrar gönder (${Fmt.countdown(_left)})' : 'Tekrar gönder';
    return Center(
      child: InkWell(
        onTap: canResend ? _resend : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Kod gelmedi mi? '),
                TextSpan(
                  text: label,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: canResend ? AppColors.secondary : AppColors.mute,
                  ),
                ),
              ],
            ),
            style: AppTextStyles.small.copyWith(color: AppColors.mute),
          ),
        ),
      ),
    );
  }
}
