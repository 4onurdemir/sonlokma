import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/orders_providers.dart';
import '../widgets/order_bits.dart';

/// M8 Puanla: yemek ★ + esnaf ★ (ikisi zorunlu), yorum (≤ 500). Gönderince M7.a.
class M8PuanlaScreen extends ConsumerStatefulWidget {
  const M8PuanlaScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<M8PuanlaScreen> createState() => _M8PuanlaScreenState();
}

class _M8PuanlaScreenState extends ConsumerState<M8PuanlaScreen> {
  static const _maxComment = 500;
  final _comment = TextEditingController();
  int _food = 0;
  int _business = 0;
  bool _submitted = false;
  bool _loading = false;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _close() => context.canPop() ? context.pop() : context.go(AppRoutes.order(widget.orderId));

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _fieldErrors = const {};
    });
    if (_food == 0 || _business == 0 || _comment.text.length > _maxComment) return;
    setState(() => _loading = true);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final updated = await container
          .read(ordersRepositoryProvider)
          .rate(widget.orderId, foodScore: _food, businessScore: _business, comment: _comment.text);
      cacheOrder(updated);
      invalidateOrders(container, orderId: widget.orderId);
      AppSnack.show('Teşekkürler! Puanın kaydedildi.');
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.order(widget.orderId));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.fieldErrors.isNotEmpty) {
        setState(() => _fieldErrors = e.fieldErrors);
      } else if (e.code == OrderErrorCode.alreadyRated || e.code == OrderErrorCode.notRateable) {
        AppSnack.show(e.message);
      } else {
        AppSnack.show('Puanın gönderilemedi, tekrar dene.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(orderProvider(widget.orderId));
    const missing = 'Puan vermek için yıldızlara dokun.';
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Kapat', onPressed: _close),
        title: const Text('Puanla'),
        actions: [
          TextButton(
            onPressed: _close,
            style: TextButton.styleFrom(foregroundColor: AppColors.secondary, textStyle: AppTextStyles.link),
            child: const Text('Daha sonra'),
          ),
        ],
      ),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(orderProvider(widget.orderId)),
        data: (o) => ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 6, AppSpacing.page, 24),
          children: [
            AppCard(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  OrderThumb(order: o, size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.order.listing?.title ?? '',
                          style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (o.order.business != null) Text(o.order.business!.displayName, style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Yemek nasıldı?', style: AppTextStyles.h3),
            const SizedBox(height: 8),
            StarPicker(key: const Key('m8-food'), value: _food, onChanged: (v) => setState(() => _food = v)),
            if (_fieldErrors['food_score'] != null || (_submitted && _food == 0))
              _ErrText(_fieldErrors['food_score'] ?? missing),
            const SizedBox(height: 20),
            const Text('Esnaf nasıldı?', style: AppTextStyles.h3),
            const Text('Güler yüz, zamanında teslim, ilanla uyum', style: AppTextStyles.caption),
            const SizedBox(height: 8),
            StarPicker(
              key: const Key('m8-business'),
              value: _business,
              onChanged: (v) => setState(() => _business = v),
            ),
            if (_fieldErrors['business_score'] != null || (_submitted && _business == 0))
              _ErrText(_fieldErrors['business_score'] ?? missing),
            const SizedBox(height: 20),
            Text.rich(
              TextSpan(
                text: 'Yorum ',
                children: [
                  TextSpan(
                    text: '(isteğe bağlı)',
                    style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              style: AppTextStyles.label,
            ),
            const SizedBox(height: 6),
            AppTextField(
              controller: _comment,
              maxLines: 4,
              errorText:
                  _fieldErrors['comment'] ??
                  (_comment.text.length > _maxComment ? 'Yorum en fazla $_maxComment karakter olabilir.' : null),
              onChanged: (_) => setState(() {}),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('${_comment.text.length}/$_maxComment', style: AppTextStyles.caption),
              ),
            ),
            const SizedBox(height: 20),
            AppButton(key: const Key('m8-send'), label: 'Gönder', loading: _loading, onPressed: _send),
          ],
        ),
      ),
    );
  }
}

class _ErrText extends StatelessWidget {
  const _ErrText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      style: AppTextStyles.caption.copyWith(color: AppColors.err, fontWeight: FontWeight.w600),
    ),
  );
}

/// 5 yıldız seçici (`.stars`).
class StarPicker extends StatelessWidget {
  const StarPicker({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: InkResponse(
              onTap: () => onChanged(i),
              radius: 24,
              child: Icon(
                i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 36,
                color: i <= value ? AppColors.secondary : const Color(0xFFD8C5B4),
                semanticLabel: '$i yıldız',
              ),
            ),
          ),
      ],
    );
  }
}
