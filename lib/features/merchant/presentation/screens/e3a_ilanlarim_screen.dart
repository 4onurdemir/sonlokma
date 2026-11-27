import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// E3.a · İlanlarım — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e3a.
class E3aIlanlarimScreen extends StatelessWidget {
  const E3aIlanlarimScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'E3.a',
      title: 'İlanlarım',
      description: 'Yayında / geçmiş ilanlar, satır menüsü.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Düzenle (örnek)',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.merchantListingEdit(MockIds.listing)),
        ),
      ],
    );
  }
}
