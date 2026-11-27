import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// E5 · Teslim et — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e5.
class E5TeslimEtScreen extends StatelessWidget {
  const E5TeslimEtScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'E5',
      title: 'Teslim et',
      description: 'QR okut | Kod gir (4 hane); E5.a onay sheet\'i.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Teslim tamam (örnek)',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.merchantDelivered(MockIds.order)),
        ),
      ],
    );
  }
}
