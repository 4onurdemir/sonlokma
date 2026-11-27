import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/report_form.dart';

/// M9 Raporla (rota hâli). Uygulama içinde M4/M5/M7.a bunu yüksek sheet olarak açar (`showReportSheet`);
/// bu ekran derin bağlantı / rota ile gelindiğinde aynı formu tam ekranda gösterir.
class M9RaporlaScreen extends StatelessWidget {
  const M9RaporlaScreen({super.key, required this.targetType, required this.targetId, this.orderId});
  final String targetType;
  final String targetId;
  final String? orderId;

  @override
  Widget build(BuildContext context) {
    void close() => context.canPop() ? context.pop() : context.go(AppRoutes.discover);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(targetType == 'listing' ? 'İlanı raporla' : 'Esnafı raporla'),
        leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Kapat', onPressed: close),
      ),
      body: SafeArea(
        top: false,
        child: ReportForm(targetType: targetType, targetId: targetId, orderId: orderId, onDone: close),
      ),
    );
  }
}
