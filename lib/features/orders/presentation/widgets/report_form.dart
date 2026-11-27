import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/orders_providers.dart';

/// M9 sebepleri (sözleşme §2).
const kListingReportReasons = <(String, String)>[
  ('product_mismatch', 'Ürün ilandakinden farklıydı'),
  ('spoiled', 'Bozuk/bayat ürün'),
  ('misleading_price', 'Fiyat yanıltıcı'),
  ('inappropriate_content', 'Uygunsuz fotoğraf/içerik'),
  ('other', 'Diğer'),
];
const kBusinessReportReasons = <(String, String)>[
  ('not_delivered', 'Teslim etmedi / QR okutmadı'),
  ('rude', 'Kaba davranış'),
  ('hygiene', 'Hijyen sorunu'),
  ('fake_business', 'Sahte işletme şüphesi'),
  ('other', 'Diğer'),
];

/// M9'u yüksek sheet olarak açar (tasarım). Gönderilince `true`.
Future<bool?> showReportSheet(
  BuildContext context, {
  required String targetType,
  required String targetId,
  String? subtitle,
  String? orderId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet))),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ReportForm(
        targetType: targetType,
        targetId: targetId,
        subtitle: subtitle,
        orderId: orderId,
        asSheet: true,
        onDone: () => Navigator.of(context).pop(true),
      ),
    ),
  );
}

/// M9 Raporla formu: başlık, sebep radyo listesi, açıklama, bilgi notu, Gönder.
class ReportForm extends ConsumerStatefulWidget {
  const ReportForm({
    super.key,
    required this.targetType,
    required this.targetId,
    this.subtitle,
    this.orderId,
    this.asSheet = false,
    required this.onDone,
  });

  final String targetType; // listing | business
  final String targetId;
  final String? subtitle;
  final String? orderId;
  final bool asSheet;
  final VoidCallback onDone;

  @override
  ConsumerState<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<ReportForm> {
  final _desc = TextEditingController();
  String? _reason;
  bool _submitted = false;
  bool _loading = false;
  Map<String, String> _fieldErrors = const {};

  bool get _isListing => widget.targetType == 'listing';
  List<(String, String)> get _reasons => _isListing ? kListingReportReasons : kBusinessReportReasons;

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  String? get _reasonError => _fieldErrors['reason'] ?? (_submitted && _reason == null ? 'Bir sebep seç.' : null);
  String? get _descError =>
      _fieldErrors['description'] ??
      (_submitted && _reason == 'other' && _desc.text.trim().isEmpty ? 'Kısaca ne olduğunu yaz.' : null);

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _fieldErrors = const {};
    });
    if (_reasonError != null || _descError != null) return;
    setState(() => _loading = true);
    try {
      await ref
          .read(ordersRepositoryProvider)
          .report(
            ReportInput(
              targetType: widget.targetType,
              targetId: widget.targetId,
              reason: _reason!,
              description: _desc.text,
              orderId: widget.orderId,
            ),
          );
      AppSnack.show('Raporun alındı. Teşekkürler.');
      if (mounted) widget.onDone();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.fieldErrors.isNotEmpty) {
        setState(() => _fieldErrors = e.fieldErrors);
      } else {
        AppSnack.show(e.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(AppSpacing.page, widget.asSheet ? 8 : 4, AppSpacing.page, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.asSheet) ...[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: AppColors.sheetHandle, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Text(_isListing ? 'İlanı raporla' : 'Esnafı raporla', style: AppTextStyles.h2.copyWith(fontSize: 20)),
          ],
          if (widget.subtitle != null) ...[
            const SizedBox(height: 4),
            Text(widget.subtitle!, style: AppTextStyles.bodyMute.copyWith(fontSize: 13)),
          ],
          const SizedBox(height: 12),
          RadioGroup<String>(
            groupValue: _reason,
            onChanged: (v) => setState(() => _reason = v),
            child: Column(
              children: [
                for (final (value, label) in _reasons)
                  InkWell(
                    onTap: () => setState(() => _reason = value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Radio<String>(value: value, visualDensity: VisualDensity.compact),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              label,
                              style: AppTextStyles.small.copyWith(
                                fontWeight: _reason == value ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_reasonError != null)
            Text(
              _reasonError!,
              style: AppTextStyles.caption.copyWith(color: AppColors.err, fontWeight: FontWeight.w600),
            ),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              text: 'Açıklama ',
              children: [
                TextSpan(
                  text: _reason == 'other' ? '(zorunlu)' : '(isteğe bağlı)',
                  style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            style: AppTextStyles.label,
          ),
          const SizedBox(height: 6),
          AppTextField(
            controller: _desc,
            maxLines: 3,
            errorText: _descError,
            onChanged: (_) {
              if (_submitted) setState(() {});
            },
          ),
          const SizedBox(height: 12),
          const NoteBox(text: 'Raporlar ekibimiz tarafından incelenir. Asılsız raporlar hesabını etkileyebilir.'),
          const SizedBox(height: 12),
          AppButton(label: 'Gönder', loading: _loading, onPressed: _send),
        ],
      ),
    );
  }
}
