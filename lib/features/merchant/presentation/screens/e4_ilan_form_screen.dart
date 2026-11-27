import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/widgets/widgets.dart';

/// E4 · İlan oluştur / düzenle — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e4.
class E4IlanFormScreen extends StatelessWidget {
  const E4IlanFormScreen({super.key, this.listingId});
  final String? listingId;

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      code: 'E4',
      title: 'İlan oluştur / düzenle',
      description: 'Zorunlu + isteğe bağlı alanlar, doğrulama, E4.b yayından kaldır.',
      showAppBar: true,
      actions: [
        AppButton(
          label: 'Önizleme',
          size: AppButtonSize.small,
          expand: false,
          variant: AppButtonVariant.tonal,
          onPressed: () => context.push(AppRoutes.merchantListingPreview),
        ),
      ],
    );
  }
}
