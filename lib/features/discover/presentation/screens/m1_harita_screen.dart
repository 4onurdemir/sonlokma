import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/mock/mock_data.dart';
import '../../../../core/widgets/widgets.dart';

/// M1 · Keşfet · Harita — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m1.
class M1HaritaScreen extends StatelessWidget {
  const M1HaritaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'M1',
      title: 'Keşfet · Harita',
      description: 'Esnaf pinleri (flutter_map + OSM), ortak üst çubuk, Harita | Liste anahtarı.',
      showAppBar: false,
      actions: [
        AppButton(
          label: 'Liste',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.discoverList),
        ),
        AppButton(
          label: 'Eve dönüş',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.goingHome),
        ),
        AppButton(
          label: 'İlan (örnek)',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.listing(MockIds.listing)),
        ),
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
