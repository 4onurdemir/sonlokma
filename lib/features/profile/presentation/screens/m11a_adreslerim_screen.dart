import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/widgets.dart';

/// M11.a · Adreslerim — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m11a.
class M11aAdreslerimScreen extends StatelessWidget {
  const M11aAdreslerimScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M11.a',
      title: 'Adreslerim',
      description: 'Ev / iş adresleri.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Adres ekle',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.addressNew),
        ),
      ],
    );
  }
}
