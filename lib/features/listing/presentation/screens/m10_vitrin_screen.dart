import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// M10 · Vitrin — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m10.
class M10VitrinScreen extends StatelessWidget {
  const M10VitrinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M10',
      title: 'Vitrin',
      description: 'Haftalık | Aylık | Yıllık lider tablosu.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Esnaf (örnek)',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.business(MockIds.business)),
        ),
      ],
    );
  }
}
