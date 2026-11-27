import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/providers/auth_providers.dart';

/// E1 · İşletme kaydı — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e1.
class E1IsletmeKaydiScreen extends ConsumerWidget {
  const E1IsletmeKaydiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlaceholderScreen(
      code: 'E1',
      title: 'İşletme kaydı',
      description: '3 adım: işletme, belgeler, şubeler.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Şube ekle',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.merchantBranchNew),
        ),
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
