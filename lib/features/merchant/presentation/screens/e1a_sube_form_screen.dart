import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';

/// E1.a · Şube ekle / düzenle — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #e1a.
class E1aSubeFormScreen extends StatelessWidget {
  const E1aSubeFormScreen({super.key, this.branchId});
  final String? branchId;

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      code: 'E1.a',
      title: 'Şube ekle / düzenle',
      description: 'Ad, adres, konum, telefon.',
      showAppBar: true,
    );
  }
}
