import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_order_widgets.dart';
import '../widgets/merchant_widgets.dart';

/// E7 · Müşteriyi puanla: alttan panel (sheet görünümü); yıldız zorunlu, not ≤ 300.
class E7MusteriyiPuanlaScreen extends ConsumerStatefulWidget {
  const E7MusteriyiPuanlaScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<E7MusteriyiPuanlaScreen> createState() => _E7MusteriyiPuanlaScreenState();
}

class _E7MusteriyiPuanlaScreenState extends ConsumerState<E7MusteriyiPuanlaScreen> {
  final _note = TextEditingController();
  int _score = 0;
  bool _submitted = false;
  bool _loading = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _close() => context.canPop() ? context.pop() : context.go(AppRoutes.merchantOrders);

  Future<void> _send() async {
    setState(() => _submitted = true);
    if (_score == 0) return;
    setState(() => _loading = true);
    try {
      await ref.read(merchantRepositoryProvider).rateCustomer(widget.orderId, score: _score, comment: _note.text);
      refreshMerchantData(ref);
      AppSnack.show('Puanın kaydedildi.');
      if (mounted) _close();
    } on ApiException catch (e) {
      AppSnack.show(e.message);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(merchantOrderProvider(widget.orderId));
    final bottom = MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.scrim,
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _close),
          ),
          Container(
            // Klavye açıkken panel ekrana sığmazsa içerik kayar ("Gönder" erişilebilir kalır).
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).top,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
            ),
            padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
            child: SingleChildScrollView(
              child: AsyncView(
                value: value,
                onRetry: () => ref.invalidate(merchantOrderProvider(widget.orderId)),
                loading: const SizedBox(height: 280, child: Center(child: GunSonuLoader())),
                data: (o) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(color: AppColors.sheetHandle, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(child: Text('Müşteriyi puanla', style: AppTextStyles.h2.copyWith(fontSize: 20))),
                        GestureDetector(
                          onTap: _close,
                          child: Text('Daha sonra', style: AppTextStyles.link.copyWith(fontSize: 13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        CustomerAvatar(o.initials),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(o.customerName, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                              Text(
                                [
                                  orderLine(o),
                                  if (o.order.deliveredAt != null) Fmt.time(o.order.deliveredAt!),
                                ].join(' · '),
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('Müşteri nasıldı?', style: AppTextStyles.h3),
                    const SizedBox(height: 8),
                    StarPicker(value: _score, onChanged: _loading ? null : (v) => setState(() => _score = v)),
                    if (_submitted && _score == 0) ...[
                      const SizedBox(height: 6),
                      const HintLine('Puan vermek için yıldızlara dokun.', icon: Icons.error_rounded, error: true),
                    ],
                    const SizedBox(height: 14),
                    FieldBlock(
                      label: 'Not',
                      optional: true,
                      child: AppTextField(
                        controller: _note,
                        hint: 'Ör. Zamanında geldi, kibardı.',
                        maxLines: 3,
                        inputFormatters: [LengthLimitingTextInputFormatter(300)],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const NoteBox(
                      icon: Icons.visibility_off_outlined,
                      text: 'Puanın müşteriye gösterilmez, güvenliği artırmak için kullanılır.',
                    ),
                    const SizedBox(height: 14),
                    AppButton(label: 'Gönder', loading: _loading, onPressed: _send),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
