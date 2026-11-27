import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';

/// M11.b · Adres ekle / düzenle — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m11b.
class M11bAdresFormScreen extends StatelessWidget {
  const M11bAdresFormScreen({super.key, this.addressId});
  final String? addressId;

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      code: 'M11.b',
      title: 'Adres ekle / düzenle',
      description: 'Ortada sabit iğne, harita kaydırılır.',
      showAppBar: true,
    );
  }
}
