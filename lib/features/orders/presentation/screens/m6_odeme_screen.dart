import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/models/domain.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../discover/presentation/widgets/listing_card.dart' show ListingPhoto;
import '../../../discover/providers/discover_providers.dart' show businessRulesProvider;
import '../../../listing/providers/listing_providers.dart';
import '../../data/card_validation.dart';
import '../../data/uuid.dart';
import '../../providers/orders_providers.dart';
import '../widgets/ui_bits.dart';

enum _Step { summary, card, verifying, failed }

/// M6 Ödeme akışı tek ekranda: sipariş özeti → M6.a kart formu (taklit) → "Ödemen doğrulanıyor…" →
/// başarı: M6.b (rota) · hata: M6.c. `POST /orders` tek adımda sipariş + ödeme; `Idempotency-Key` ekran açılınca
/// BİR KEZ üretilir ve her denemede aynı gider (başarısız deneme anahtarı tüketmez — sözleşme §6).
class M6OdemeScreen extends ConsumerStatefulWidget {
  const M6OdemeScreen({super.key, required this.listingId});
  final String listingId;

  @override
  ConsumerState<M6OdemeScreen> createState() => _M6OdemeScreenState();
}

class _M6OdemeScreenState extends ConsumerState<M6OdemeScreen> {
  late final String _idempotencyKey = uuidV4();
  _Step _step = _Step.summary;
  String _failReason = '';
  bool _slow = false;
  Timer? _slowTimer;

  final _holder = TextEditingController();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  bool _submitted = false;
  Map<String, String> _serverErrors = const {};

  late final CheckoutDraft _draft = () {
    final d = ref.read(checkoutDraftProvider);
    if (d != null && d.listingId == widget.listingId) return d;
    // Derin bağlantı: M4 seçimleri yok → 1 adet, kapsız. M6'ya yalnız M4 onayıyla gelinir.
    return CheckoutDraft(listingId: widget.listingId, allergenConsent: true);
  }();

  @override
  void initState() {
    super.initState();
    for (final c in [_holder, _number, _expiry, _cvc]) {
      c.addListener(_onCardChanged);
    }
  }

  void _onCardChanged() {
    if (mounted && _step == _Step.card) setState(() {});
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    for (final c in [_holder, _number, _expiry, _cvc]) {
      c.dispose();
    }
    super.dispose();
  }

  double _total(Listing l) =>
      l.price * _draft.quantity - (_draft.bringsContainer && l.hasContainerDiscount ? l.containerDiscount! : 0);

  String? _err(String field, String? local) => _serverErrors[field] ?? (_submitted ? local : null);
  String? get _holderErr => _err('card_holder', CardValidation.holder(_holder.text));
  String? get _numberErr => _err('card_number', CardValidation.number(_number.text));
  String? get _expiryErr => _err('card_expiry', CardValidation.expiry(_expiry.text));
  String? get _cvcErr => _err('card_cvc', CardValidation.cvc(_cvc.text));

  Future<void> _pay(Listing l) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _serverErrors = const {};
    });
    if ([_holderErr, _numberErr, _expiryErr, _cvcErr].any((e) => e != null)) return;
    final container = ProviderScope.containerOf(context, listen: false);

    setState(() {
      _step = _Step.verifying;
      _slow = false;
    });
    _slowTimer?.cancel();
    _slowTimer = Timer(const Duration(seconds: 30), () {
      if (mounted) setState(() => _slow = true);
    });

    try {
      final order = await ref
          .read(ordersRepositoryProvider)
          .placeOrder(
            PlaceOrderInput(
              listingId: l.id,
              quantity: _draft.quantity,
              bringsContainer: _draft.bringsContainer,
              allergenConsent: _draft.allergenConsent,
              cardNumber: CardValidation.digits(_number.text),
              cardExpiry: _expiry.text.trim(),
              cardCvc: _cvc.text.trim(),
              cardHolder: _holder.text.trim(),
            ),
            idempotencyKey: _idempotencyKey,
          );
      _slowTimer?.cancel();
      cacheOrder(order);
      invalidateOrders(container);
      container.invalidate(listingProvider(l.id));
      container.read(checkoutDraftProvider.notifier).clear();
      if (!mounted) return;
      context.go(AppRoutes.orderPlaced(order.id));
    } on ApiException catch (e) {
      _slowTimer?.cancel();
      if (!mounted) return;
      await _handleError(e, l);
    }
  }

  Future<void> _handleError(ApiException e, Listing l) async {
    const stockCodes = {
      OrderErrorCode.outOfStock,
      OrderErrorCode.insufficientStock,
      OrderErrorCode.listingUnavailable,
      OrderErrorCode.businessUnavailable,
    };
    if (e.isValidation) {
      final cardErrors = Map.of(e.fieldErrors)..removeWhere((k, _) => !k.startsWith('card_'));
      setState(() {
        _step = _Step.card;
        _serverErrors = cardErrors;
      });
      if (cardErrors.isEmpty) AppSnack.show(e.message);
      return;
    }
    if (stockCodes.contains(e.code)) {
      ref.invalidate(listingProvider(l.id));
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ödeme tamamlanamadı.', textAlign: TextAlign.center),
          content: Text(e.message, textAlign: TextAlign.center),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: TextButton.styleFrom(foregroundColor: AppColors.heading),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
      if (mounted) _backToListing();
      return;
    }
    setState(() {
      _failReason = e.message;
      _step = _Step.failed;
    });
  }

  void _backToListing() => context.canPop() ? context.pop() : context.go(AppRoutes.listing(widget.listingId));

  Future<void> _confirmLeaveCard() async {
    final stay = await showConfirmDialog(
      context,
      title: 'Ödemeden vazgeçmek istiyor musun?',
      cancelLabel: 'Vazgeç',
      confirmLabel: 'Devam et',
    );
    if (!stay && mounted) setState(() => _step = _Step.summary);
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(listingProvider(widget.listingId));
    if (value.hasError && value is! AsyncLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ödeme')),
        body: ErrorState(error: value.error, onRetry: () => ref.invalidate(listingProvider(widget.listingId))),
      );
    }
    return AsyncView(
      value: value,
      onRetry: () => ref.invalidate(listingProvider(widget.listingId)),
      loading: Scaffold(
        appBar: AppBar(title: const Text('Ödeme')),
        body: const SkeletonList(count: 3, itemHeight: 90),
      ),
      data: (l) => switch (_step) {
        _Step.summary => _SummaryView(
          listing: l,
          draft: _draft,
          total: _total(l),
          onPay: () => setState(() => _step = _Step.card),
        ),
        _Step.card => _CardFormView(
          total: _total(l),
          holder: _holder,
          number: _number,
          expiry: _expiry,
          cvc: _cvc,
          holderErr: _holderErr,
          numberErr: _numberErr,
          expiryErr: _expiryErr,
          cvcErr: _cvcErr,
          onClose: _confirmLeaveCard,
          onPay: () => _pay(l),
        ),
        _Step.verifying => _VerifyingView(
          summary: [Fmt.money(_total(l)), ?l.business?.displayName].join(' · '),
          slow: _slow,
        ),
        _Step.failed => _FailedView(
          reason: _failReason,
          onRetry: () => setState(() {
            _step = _Step.card;
            _serverErrors = const {};
          }),
          onCancel: _backToListing,
        ),
      },
    );
  }
}

/// M6 Sipariş özeti.
class _SummaryView extends ConsumerWidget {
  const _SummaryView({required this.listing, required this.draft, required this.total, required this.onPay});
  final Listing listing;
  final CheckoutDraft draft;
  final double total;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = listing;
    // İptal penceresi sunucu ayarı; yüklenene kadar iptal satırı gösterilmez (sahte saat yazılmaz).
    final rules = ref.watch(businessRulesProvider).value;
    final deadline = rules == null ? null : l.pickupStart.subtract(rules.cancelWindow);
    final container = draft.bringsContainer && l.hasContainerDiscount;
    final business = l.business?.displayName;
    final branch = l.branch?.name;
    return Scaffold(
      appBar: AppBar(title: const Text('Ödeme')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 16),
        children: [
          AppCard(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: SizedBox(width: 56, height: 56, child: ListingPhoto(listing: l, emojiSize: 28)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.title, style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700)),
                      if (business != null) Text([business, ?branch].join(' · '), style: AppTextStyles.caption),
                      Row(
                        children: [
                          Icon(Icons.schedule_rounded, size: 14, color: AppColors.heading),
                          const SizedBox(width: 4),
                          Text(
                            Fmt.pickupWindow(l.pickupStart, l.pickupEnd),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.heading,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              children: [
                KvRow('Ürün (${draft.quantity} adet)', Fmt.money(l.price * draft.quantity)),
                KvRow(
                  'Kabını getir indirimi',
                  container ? '−${Fmt.money(l.containerDiscount!)}' : '—',
                  valueColor: container ? AppColors.ok : AppColors.mute,
                ),
                KvRow('Ödenecek', Fmt.money(total), total: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AccordionCard(
            icon: Icons.shield_outlined,
            title: 'Ödemeden önce bil',
            child: Column(
              children: [
                _InfoLine(
                  icon: Icons.lock_rounded,
                  color: AppColors.ok,
                  text: const TextSpan(
                    text: 'Ödemen, siparişi teslim alana kadar güvenli şekilde bekletilir; teslimde esnafa geçer.',
                  ),
                ),
                if (rules != null && deadline != null)
                  _InfoLine(
                    icon: Icons.event_busy_rounded,
                    text: DateTime.now().isBefore(deadline)
                        ? TextSpan(
                            children: [
                              const TextSpan(text: 'Teslim aralığı başlamadan '),
                              TextSpan(
                                text: '${rules.cancelWindowLabel} öncesine kadar (${Fmt.time(deadline)})',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              const TextSpan(
                                text: ' iptal edersen paranın tamamı iade edilir. Sonrasında iptal yapılamaz.',
                              ),
                            ],
                          )
                        : TextSpan(text: 'İptal süresi doldu (${Fmt.time(deadline)}). Bu sipariş iptal edilemez.'),
                  ),
                _InfoLine(
                  icon: Icons.person_off_rounded,
                  color: AppColors.err,
                  text: const TextSpan(
                    text: 'Teslim aralığında gelmezsen sipariş "gelmedi" sayılır ve ödeme iade edilmez.',
                  ),
                ),
                const _InfoLine(
                  icon: Icons.storefront_rounded,
                  text: TextSpan(text: 'Dükkândayken uygulamada "Dükkândayım"a bas.'),
                ),
                _InfoLine(
                  icon: Icons.gavel_rounded,
                  color: AppColors.mute,
                  text: const TextSpan(text: 'Çabuk bozulabilen gıda olduğu için cayma hakkı yoktur.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CheckRow(
            value: true,
            locked: true,
            text: 'Alerjen ve içerik sorumluluğunu kabul ettim.',
            textStyle: AppTextStyles.caption,
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.credit_card_rounded, color: AppColors.heading),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kart ile öde',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
                      ),
                      Text('Demo sürümü: gerçek tahsilat yapılmaz, kart bilgisi saklanmaz.', style: AppTextStyles.tiny),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: AppButton(
          key: const Key('m6-pay'),
          label: '${Fmt.money(total)} Öde',
          icon: Icons.lock_rounded,
          onPressed: onPay,
        ),
      ),
    );
  }
}

/// M6.a Kart formu (taklit).
class _CardFormView extends StatelessWidget {
  const _CardFormView({
    required this.total,
    required this.holder,
    required this.number,
    required this.expiry,
    required this.cvc,
    required this.holderErr,
    required this.numberErr,
    required this.expiryErr,
    required this.cvcErr,
    required this.onClose,
    required this.onPay,
  });
  final double total;
  final TextEditingController holder;
  final TextEditingController number;
  final TextEditingController expiry;
  final TextEditingController cvc;
  final String? holderErr;
  final String? numberErr;
  final String? expiryErr;
  final String? cvcErr;
  final VoidCallback onClose;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onClose();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Kapat', onPressed: onClose),
          title: const Text('Güvenli ödeme'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Icon(Icons.verified_user_rounded, color: AppColors.ok),
            ),
          ],
        ),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 16),
          children: [
            const NoteBox(
              variant: NoteVariant.demo,
              title: 'Test kartı:',
              text: '4111 1111 1111 1111 · SKT ileri bir tarih · CVC herhangi 3 hane. Red kartı: 4000 0000 0000 0002',
            ),
            const SizedBox(height: 16),
            _CardPreview(holder: holder.text, number: number.text, expiry: expiry.text),
            const SizedBox(height: 16),
            AppTextField(
              key: const Key('card-holder'),
              label: 'Kart üzerindeki ad',
              controller: holder,
              hint: 'Ad Soyad',
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              errorText: holderErr,
            ),
            const SizedBox(height: 16),
            AppTextField(
              key: const Key('card-number'),
              label: 'Kart numarası',
              controller: number,
              hint: '0000 0000 0000 0000',
              prefixIcon: Icons.credit_card_rounded,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [CardNumberFormatter()],
              errorText: numberErr,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppTextField(
                    key: const Key('card-expiry'),
                    label: 'Son kullanma (AA/YY)',
                    controller: expiry,
                    hint: 'AA/YY',
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [CardExpiryFormatter()],
                    errorText: expiryErr,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppTextField(
                    key: const Key('card-cvc'),
                    label: 'CVC',
                    controller: cvc,
                    hint: '•••',
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                    errorText: cvcErr,
                    onSubmitted: (_) => onPay(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Demo sürümü: gerçek tahsilat yapılmaz, kart bilgisi saklanmaz.',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption,
            ),
          ],
        ),
        bottomNavigationBar: BottomBar(
          child: AppButton(
            key: const Key('m6a-pay'),
            label: '${Fmt.money(total)} Öde',
            icon: Icons.lock_rounded,
            onPressed: onPay,
          ),
        ),
      ),
    );
  }
}

/// "Ödemen doğrulanıyor…" (tam ekran, geri kapalı; 30 sn'yi geçerse Siparişlerim'e yönlendirme).
class _VerifyingView extends StatelessWidget {
  const _VerifyingView({required this.summary, required this.slow});
  final String summary;
  final bool slow;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 40, 60),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GunSonuLoader(size: 84),
                  const SizedBox(height: 26),
                  Text('Ödemen doğrulanıyor…', style: AppTextStyles.h2, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  Text(
                    'Bu birkaç saniye sürebilir. Uygulamayı kapatma.',
                    style: AppTextStyles.bodyMute,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_rounded, size: 16, color: AppColors.ok),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(summary, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  if (slow) ...[
                    const SizedBox(height: 24),
                    const NoteBox(text: "Ödemen kontrol ediliyor. Siparişlerim'den durumunu görebilirsin."),
                    const SizedBox(height: 12),
                    AppButton.outline(label: 'Siparişlerime git', onPressed: () => context.go(AppRoutes.orders)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// M6.c Ödeme tamamlanamadı.
class _FailedView extends StatelessWidget {
  const _FailedView({required this.reason, required this.onRetry, required this.onCancel});
  final String reason;
  final VoidCallback onRetry;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onCancel();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 72, AppSpacing.page, 16),
            child: Column(
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(color: AppColors.errSoft, shape: BoxShape.circle),
                  child: Icon(Icons.credit_card_off_rounded, size: 52, color: AppColors.err),
                ),
                const SizedBox(height: 22),
                Text('Ödeme tamamlanamadı.', style: AppTextStyles.h1, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SEBEP', style: AppTextStyles.overline),
                        const SizedBox(height: 4),
                        Text(reason, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const NoteBox(
                  variant: NoteVariant.ok,
                  icon: Icons.info_outline_rounded,
                  text:
                      'Kartından para çekilmedi. Ürün rezervasyonu kaldırıldı; tekrar denersen stok yeniden kontrol edilir.',
                ),
                const Spacer(),
                AppButton(key: const Key('m6c-retry'), label: 'Tekrar dene', onPressed: onRetry),
                const SizedBox(height: 8),
                AppButton.text(label: 'Vazgeç', size: AppButtonSize.large, onPressed: onCancel),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text, this.color});
  final IconData icon;
  final InlineSpan text;
  final Color? color; // varsayılan: heading

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color ?? AppColors.heading),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(text, style: AppTextStyles.caption.copyWith(color: AppColors.noteInk, height: 1.45)),
          ),
        ],
      ),
    );
  }
}

/// Kartın canlı önizlemesi (tasarım M6.a koyu kart).
class _CardPreview extends StatelessWidget {
  const _CardPreview({required this.holder, required this.number, required this.expiry});
  final String holder;
  final String number;
  final String expiry;

  @override
  Widget build(BuildContext context) {
    final white75 = Colors.white.withValues(alpha: .75);
    return Container(
      height: 178,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppPalette.light.primary, AppPalette.light.primary, AppPalette.light.ink],
          stops: [0, .45, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -50,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.accent.withValues(alpha: .22)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 28,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        gradient: LinearGradient(colors: [AppColors.accentSoft, AppColors.accent]),
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.contactless_outlined, color: Colors.white.withValues(alpha: .8)),
                  ],
                ),
                const Spacer(),
                Text(
                  number.isEmpty ? '•••• •••• •••• ••••' : number,
                  style: AppTextStyles.h3.copyWith(
                    color: Colors.white,
                    fontSize: 21,
                    letterSpacing: 1.2,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        holder.isEmpty ? 'AD SOYAD' : holder.toUpperCase(),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .7, color: white75),
                      ),
                    ),
                    Text(
                      expiry.isEmpty ? 'AA/YY' : expiry,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: white75),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
