import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/providers/auth_providers.dart';

/// M11 · Profil — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m11.
class M11ProfilScreen extends ConsumerWidget {
  const M11ProfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlaceholderScreen(
      code: 'M11',
      title: 'Profil',
      description: 'Tasarruf sayacı, adreslerim, analitiğim, çıkış.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Adreslerim',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.addresses),
        ),
        AppButton(
          label: 'Analitiğim',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.myAnalytics),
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
