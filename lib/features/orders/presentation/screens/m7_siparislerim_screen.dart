import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// M7 · Siparişlerim — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m7.
class M7SiparislerimScreen extends StatelessWidget {
  const M7SiparislerimScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M7',
      title: 'Siparişlerim',
      description: 'Aktif | Geçmiş sekmeleri.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Sipariş (örnek)',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.order(MockIds.order)),
        ),
      ],
    );
  }
}
