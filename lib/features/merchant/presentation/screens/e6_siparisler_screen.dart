import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// E6 · Siparişler — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e6.
class E6SiparislerScreen extends StatelessWidget {
  const E6SiparislerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'E6',
      title: 'Siparişler',
      description: 'Bekleyen | Teslim edilen | Gelmeyen | İtirazlı.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Sipariş (örnek)',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.merchantOrder(MockIds.order)),
        ),
      ],
    );
  }
}
