import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// M2 · Keşfet · Liste — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m2.
class M2ListeScreen extends StatelessWidget {
  const M2ListeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M2',
      title: 'Keşfet · Liste',
      description: '2 sütunlu ilan ızgarası, filtre (M2.a) ve sıralama (M2.b) sheet\'leri.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'İlan (örnek)',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.listing(MockIds.listing)),
        ),
      ],
    );
  }
}
