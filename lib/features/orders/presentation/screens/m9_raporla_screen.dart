import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';

/// M9 · Raporla — YER TUTUCU. Şartname: ekran-sartnamesi.md, tasarım: mobil-ekranlar.html #m9.
class M9RaporlaScreen extends StatelessWidget {
  const M9RaporlaScreen({super.key, required this.targetType, required this.targetId});
  final String targetType;
  final String targetId;

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      code: 'M9',
      title: 'Raporla',
      description: 'Hedefe göre sebep listesi + açıklama.',
      showAppBar: true,
    );
  }
}
