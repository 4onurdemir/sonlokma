import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/providers/auth_providers.dart';

/// E9 · İşletmem — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e9.
class E9IsletmemScreen extends ConsumerWidget {
  const E9IsletmemScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlaceholderScreen(
      code: 'E9',
      title: 'İşletmem',
      description: 'İşletme bilgisi, şubeler, IBAN, çıkış.',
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
