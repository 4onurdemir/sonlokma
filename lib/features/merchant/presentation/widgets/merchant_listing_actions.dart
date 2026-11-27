import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';

/// İlanı yayınla (yeni) ya da kaydet (düzenleme). Başarıda Snackbar + listeleri tazeler.
/// Hata [ApiException] olarak fırlar (alan hataları E4'te gösterilir).
Future<ListingResult> saveListing(WidgetRef ref, ListingDraft draft) async {
  final repo = ref.read(merchantRepositoryProvider);
  final result = draft.isEdit ? await repo.updateListing(draft.listingId!, draft) : await repo.createListing(draft);
  refreshMerchantData(ref);
  final msg = draft.isEdit ? 'Değişiklikler kaydedildi.' : 'İlanın yayında!';
  AppSnack.show(result.warnings.isEmpty ? msg : '$msg ${result.warnings.first}');
  return result;
}

/// E4.b · Yayından kaldır dialogu. `true` → kaldırıldı.
Future<bool> confirmAndRemoveListing(BuildContext context, WidgetRef ref, MerchantListing listing) async {
  final pending = listing.openOrderCount;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(color: AppColors.errSoft, shape: BoxShape.circle),
        child: const Icon(Icons.visibility_off_rounded, color: AppColors.err),
      ),
      title: const Text('İlanı yayından kaldırmak istiyor musun?', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Yeni sipariş alınamaz.', textAlign: TextAlign.center),
          if (pending > 0) ...[
            const SizedBox(height: 12),
            NoteBox(
              variant: NoteVariant.error,
              icon: Icons.undo_rounded,
              text:
                  'Bu ilanın $pending bekleyen siparişi var. Bu siparişler iptal edilip müşterilere tam iade yapılacak.',
            ),
          ],
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: AppColors.err),
          child: const Text('Kaldır'),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    final r = await ref.read(merchantRepositoryProvider).removeListing(listing.id);
    refreshMerchantData(ref);
    AppSnack.show(
      r.refundedOrders > 0
          ? 'İlan yayından kaldırıldı. ${r.refundedOrders} sipariş iade edildi.'
          : 'İlan yayından kaldırıldı.',
    );
    return true;
  } on ApiException catch (e) {
    AppSnack.show(e.message);
    return false;
  }
}
