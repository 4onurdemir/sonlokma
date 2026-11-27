import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../auth/providers/auth_providers.dart';

/// E2 · Onay bekleniyor — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e2.
class E2OnayBekleniyorScreen extends ConsumerWidget {
  const E2OnayBekleniyorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlaceholderScreen(
      code: 'E2',
      title: 'Onay bekleniyor',
      description: '30 sn\'de bir yoklar; onaylanınca tek seferlik kutlama; reddedilince düzelt (E1).',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Çıkış yap',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.outline,
          icon: Icons.logout_rounded,
          onPressed: () => ref.read(authControllerProvider.notifier).logout(),
        ),
      ],
    );
  }
}
