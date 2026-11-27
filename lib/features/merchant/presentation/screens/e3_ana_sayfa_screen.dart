import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/widgets.dart';

/// E3 · Ana sayfa — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e3.
class E3AnaSayfaScreen extends StatelessWidget {
  const E3AnaSayfaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'E3',
      title: 'Ana sayfa',
      description: 'Bugünün özeti, bugünkü ilanlar, + İlan oluştur.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'İlan oluştur',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.merchantListingNew),
        ),
        AppButton(
          label: 'Tüm ilanlarım',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.merchantListings),
        ),
      ],
    );
  }
}
