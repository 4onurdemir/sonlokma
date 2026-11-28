import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/profile_providers.dart';
import 'm11b_adres_form_screen.dart';

/// M11.a · Adreslerim (ev / iş). Tasarım: mobil-ekranlar.html #m11a.
class M11aAdreslerimScreen extends ConsumerWidget {
  const M11aAdreslerimScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(addressesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Adreslerim')),
      body: AsyncView<List<Address>>(
        value: value,
        onRetry: () => ref.invalidate(addressesProvider),
        loading: const SkeletonList(count: 2, itemHeight: 84),
        data: (list) {
          final sorted = [...list]..sort((a, b) => _order(a.label.value).compareTo(_order(b.label.value)));
          final missing = [AddressLabels.home, AddressLabels.work].where((l) => !list.any((a) => a.label.value == l));
          return ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 6, AppSpacing.page, 24),
            children: [
              if (sorted.isNotEmpty) AppListCard(children: [for (final a in sorted) _AddressRow(address: a)]),
              if (sorted.isNotEmpty) const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Eve dönüş modunda tek dokunuşla seçmek için kullanılır. Yalnızca ev ve iş adresi kaydedilir.',
                  style: AppTextStyles.caption,
                ),
              ),
              for (final l in missing) ...[const SizedBox(height: 12), _AddCard(label: l)],
            ],
          );
        },
      ),
    );
  }

  static int _order(String l) => switch (l) {
    AddressLabels.home => 0,
    AddressLabels.work => 1,
    _ => 2,
  };
}

IconData _iconFor(String label) => switch (label) {
  AddressLabels.home => Icons.home_rounded,
  AddressLabels.work => Icons.work_rounded,
  _ => Icons.place_rounded,
};

class _AddressRow extends ConsumerWidget {
  const _AddressRow({required this.address});
  final Address address;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await confirmAddressDelete(context, address);
    if (!ok) return;
    try {
      await ref.read(profileRepositoryProvider).deleteAddress(address.id);
      ref.invalidate(addressesProvider);
    } on ApiException catch (e) {
      AppSnack.show(e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = address.label.label.isEmpty ? AddressLabels.name(address.label.value) : address.label.label;
    return Dismissible(
      key: ValueKey(address.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.errSoft,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline_rounded, color: AppColors.err),
      ),
      confirmDismiss: (_) async {
        await _delete(context, ref);
        return false; // liste provider'dan yenilenir
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 6, 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.accentSoft, shape: BoxShape.circle),
              child: Icon(_iconFor(address.label.value), color: AppColors.heading),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    address.title.isEmpty ? name : address.title,
                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (address.addressText != null && address.addressText!.isNotEmpty)
                    Text(address.addressText!, style: AppTextStyles.caption),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.addressEdit(address.id)),
                    child: Text('Düzenle', style: AppTextStyles.link),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Diğer',
              icon: Icon(Icons.more_vert_rounded, color: AppColors.ink),
              onSelected: (v) => v == 'edit' ? context.push(AppRoutes.addressEdit(address.id)) : _delete(context, ref),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Sil', style: TextStyle(color: AppColors.err)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Ev adresini silmek istiyor musun?" [Vazgeç] [Sil].
Future<bool> confirmAddressDelete(BuildContext context, Address a) {
  final name = AddressLabels.name(a.label.value);
  return showConfirmDialog(
    context,
    title: '$name adresini silmek istiyor musun?',
    confirmLabel: 'Sil',
    danger: true,
    icon: Icons.delete_outline_rounded,
  );
}

class _AddCard extends StatelessWidget {
  const _AddCard({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: () => context.push(addressNewRoute(label)),
      child: CustomPaint(
        painter: _DashedBorder(AppColors.line2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: AppColors.muteSoft, shape: BoxShape.circle),
                child: Icon(_iconFor(label), color: AppColors.mute),
              ),
              const SizedBox(width: 12),
              Text('+ ${AddressLabels.name(label)} adresi ekle', style: AppTextStyles.link.copyWith(fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  _DashedBorder(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(AppRadius.card)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, (d + 5).clamp(0, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorder old) => old.color != color;
}
