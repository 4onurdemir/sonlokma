import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import 'app_button.dart';
import 'empty_state.dart';

/// Tam ekran hata: "Bir şeyler ters gitti." + Tekrar dene. [error] verilirse mesajı ondan alır.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, this.error, this.message, this.onRetry});

  final Object? error;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final e = error;
    final isNetwork = e is ApiException && e.isNetwork;
    final text = message ?? (e is ApiException ? e.message : 'Bir şeyler ters gitti.');
    return EmptyState(
      icon: isNetwork ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      title: isNetwork ? 'Bağlantı yok' : 'Bir şeyler ters gitti.',
      message: text == 'Bir şeyler ters gitti.' ? null : text,
      actions: [
        if (onRetry != null)
          AppButton(label: 'Tekrar dene', icon: Icons.refresh_rounded, onPressed: onRetry, expand: false),
      ],
    );
  }
}

/// Ekran üstü kalıcı çevrimdışı şeridi (.offb).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.text = 'İnternet bağlantısı yok. Bazı bilgiler güncel olmayabilir.'});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFF3A241C),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 16, color: Color(0xFFD69A63)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Color(0xFFF6E7DA), fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
