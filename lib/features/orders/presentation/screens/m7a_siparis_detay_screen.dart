import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/launch.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/orders_providers.dart';
import '../widgets/order_bits.dart';
import '../widgets/report_form.dart';
import '../widgets/tr_time.dart';
import 'm7d_teslim_edildi_screen.dart';

/// M7.a Sipariş detayı: QR + 4 haneli kod (yalnız teslim aralığında), Dükkândayım (M7.b), iptal (M7.c),
/// sipariş/dükkân bilgisi, Sorun bildir. Açıkken 8 sn'de bir yoklar; `delivered` olunca M7.d.
class M7aSiparisDetayScreen extends ConsumerStatefulWidget {
  const M7aSiparisDetayScreen({super.key, required this.orderId, this.pollInterval = const Duration(seconds: 8)});
  final String orderId;
  final Duration pollInterval;

  @override
  ConsumerState<M7aSiparisDetayScreen> createState() => _M7aSiparisDetayScreenState();
}

class _M7aSiparisDetayScreenState extends ConsumerState<M7aSiparisDetayScreen> {
  Timer? _poll;
  Timer? _ticker;
  bool _locating = false;
  bool _cancelling = false;
  bool _deliveredShown = false;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(widget.pollInterval, (_) {
      final o = ref.read(orderProvider(widget.orderId)).value;
      if (o == null || o.isPaid || o.status == 'disputed') ref.invalidate(orderProvider(widget.orderId));
    });
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _onDelivered(CustomerOrder o) async {
    if (_deliveredShown) return;
    _deliveredShown = true;
    invalidateOrders(ProviderScope.containerOf(context, listen: false));
    final rate = await M7dTeslimEdildiScreen.show(context, o);
    if (rate == true && mounted) context.push(AppRoutes.rateOrder(o.id));
  }

  // ---------------- M7.b Dükkândayım ----------------
  Future<void> _checkIn(CustomerOrder o) async {
    setState(() => _locating = true);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final svc = ref.read(locationServiceProvider);
      var access = await svc.status();
      if (access == LocationAccess.denied) access = await svc.request();
      if (access != LocationAccess.granted) {
        if (!mounted) return;
        await _resultSheet(
          icon: Icons.location_off_rounded,
          variant: IllustrationVariant.error,
          title: 'Check-in için konum izni gerekli.',
          primaryLabel: 'Ayarları aç',
          onPrimary: () =>
              access == LocationAccess.serviceDisabled ? svc.openLocationSettings() : svc.openAppSettings(),
          secondaryLabel: 'Vazgeç',
        );
        return;
      }
      final pos = await svc.current();
      if (pos == null) {
        if (!mounted) return;
        final retry = await _resultSheet(
          icon: Icons.gps_off_rounded,
          variant: IllustrationVariant.error,
          title: 'Konumun alınamadı.',
          message: 'Açık alana çıkıp tekrar dene.',
          primaryLabel: 'Tekrar dene',
        );
        if (retry == true && mounted) unawaited(_checkIn(o));
        return;
      }
      final updated = await container
          .read(ordersRepositoryProvider)
          .checkIn(o.id, lat: pos.latitude, lng: pos.longitude);
      cacheOrder(updated);
      invalidateOrders(container, orderId: o.id);
      if (!mounted) return;
      await _resultSheet(
        icon: Icons.where_to_vote_rounded,
        variant: IllustrationVariant.ok,
        title: 'Dükkânda olduğunu esnafa bildirdik.',
        message: "QR'ını göster. Esnaf okuttuğunda teslim tamamlanır.",
        primaryLabel: 'Tamam',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == OrderErrorCode.tooFar) {
        await _resultSheet(
          icon: Icons.wrong_location_rounded,
          variant: IllustrationVariant.warn,
          title: e.message,
          primaryLabel: 'Tamam',
        );
      } else if (e.code == OrderErrorCode.outsidePickupWindow) {
        await _resultSheet(
          icon: Icons.schedule_rounded,
          variant: IllustrationVariant.warn,
          title: 'Check-in yalnızca teslim aralığında yapılabilir.',
          primaryLabel: 'Tamam',
        );
        container.invalidate(orderProvider(o.id));
      } else {
        AppSnack.show(e.message);
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// M7.b sonuç sheet'i. Birincil butona basılırsa `true`.
  Future<bool?> _resultSheet({
    required IconData icon,
    required IllustrationVariant variant,
    required String title,
    String? message,
    required String primaryLabel,
    VoidCallback? onPrimary,
    String? secondaryLabel,
  }) {
    return showAppSheet<bool>(
      context,
      showClose: false,
      child: Column(
        children: [
          IllustrationIcon(icon, variant: variant, size: 76),
          const SizedBox(height: 12),
          Text(title, style: AppTextStyles.h2, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(message, style: AppTextStyles.bodyMute, textAlign: TextAlign.center),
          ],
        ],
      ),
      footer: Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(
              label: primaryLabel,
              onPressed: () {
                Navigator.of(ctx).pop(true);
                onPrimary?.call();
              },
            ),
            if (secondaryLabel != null) ...[
              const SizedBox(height: 8),
              AppButton.text(
                label: secondaryLabel,
                size: AppButtonSize.large,
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------- M7.c İptal ----------------
  Future<void> _cancel(CustomerOrder o) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.event_busy_rounded,
      danger: true,
      title: 'Siparişi iptal et?',
      message: "${Fmt.money(o.order.total)}'nin tamamı kartına iade edilecek. Bu işlem geri alınamaz.",
      cancelLabel: 'Vazgeç',
      confirmLabel: 'İptal et',
    );
    if (!ok || !mounted) return;
    setState(() => _cancelling = true);
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      final updated = await container.read(ordersRepositoryProvider).cancel(o.id);
      cacheOrder(updated);
      invalidateOrders(container, orderId: o.id);
      AppSnack.show('Siparişin iptal edildi, iade başlatıldı.');
    } on ApiException catch (e) {
      AppSnack.show(e.message);
      container.invalidate(orderProvider(o.id));
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(orderProvider(widget.orderId), (prev, next) {
      final was = prev?.value;
      final now = next.value;
      if (was != null && now != null && !was.isDelivered && now.isDelivered) _onDelivered(now);
    });
    final value = ref.watch(orderProvider(widget.orderId));
    final o = value.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(o == null ? 'Sipariş' : 'Sipariş #${o.order.publicCode}'),
        actions: [if (o != null) Padding(padding: const EdgeInsets.only(right: 10), child: orderStatusBadge(o))],
      ),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(orderProvider(widget.orderId)),
        loading: const Padding(
          padding: EdgeInsets.all(AppSpacing.page),
          child: Column(
            children: [
              Skeleton(height: 300, radius: 16),
              SizedBox(height: 12),
              Skeleton(height: 52, radius: 14),
              SizedBox(height: 12),
              Skeleton(height: 120, radius: 16),
            ],
          ),
        ),
        data: (o) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(orderProvider(widget.orderId));
            await ref.read(orderProvider(widget.orderId).future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 24),
            children: [
              if (o.isPaid)
                _ActiveBody(
                  order: o,
                  locating: _locating,
                  cancelling: _cancelling,
                  onCheckIn: () => _checkIn(o),
                  onCancel: () => _cancel(o),
                )
              else
                _PastBody(order: o),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dükkândayım butonu (M7.b) ya da check-in kaydı.
class _CheckInSection extends StatelessWidget {
  const _CheckInSection({required this.order, required this.locating, required this.onCheckIn});
  final CustomerOrder order;
  final bool locating;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final inWindow = o.inWindow(DateTime.now());
    if (o.checkedIn) {
      return NoteBox(
        variant: NoteVariant.ok,
        icon: Icons.where_to_vote_rounded,
        title: 'Dükkânda olduğunu bildirdin · ${Fmt.time(o.order.checkedInAt!)}',
        text: 'Esnaf teslimi onaylamazsa burada olduğunu bu kayıtla kanıtlarsın.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          key: const Key('m7a-checkin'),
          label: locating ? 'Konumun alınıyor…' : 'Dükkândayım',
          icon: Icons.storefront_rounded,
          onPressed: (o.canCheckIn || (inWindow && o.qrVisible)) && !locating ? onCheckIn : null,
        ),
        const SizedBox(height: 6),
        if (o.canCheckIn || (inWindow && o.qrVisible))
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded, size: 14, color: AppColors.mute),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  locating ? 'Konumun alınıyor…' : 'Esnaf teslimi onaylamazsa, burada olduğunu bu kayıtla kanıtlarsın.',
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          )
        else
          const Text('Teslim aralığında aktif olur.', style: AppTextStyles.caption, textAlign: TextAlign.center),
      ],
    );
  }
}

/// İptal bölümü (M7.c'ye götürür) ya da "İptal süresi doldu".
class _CancelSection extends StatelessWidget {
  const _CancelSection({required this.order, required this.cancelling, required this.onCancel});
  final CustomerOrder order;
  final bool cancelling;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: o.canCancel
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Teslim aralığı başlamadan 1 saat öncesine kadar ('),
                      TextSpan(
                        text: Fmt.time(o.cancelDeadline!),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const TextSpan(text: ') ücretsiz iptal edebilirsin.'),
                    ],
                  ),
                  style: AppTextStyles.small,
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const Key('m7a-cancel'),
                    onPressed: cancelling ? null : onCancel,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.err,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      textStyle: AppTextStyles.small.copyWith(fontWeight: FontWeight.w800),
                    ),
                    child: Text(cancelling ? 'İptal ediliyor…' : 'Siparişi iptal et'),
                  ),
                ),
              ],
            )
          : Text('İptal süresi doldu (${Fmt.time(o.cancelDeadline!)}).', style: AppTextStyles.small),
    );
  }
}

/// Geçmiş sipariş durum kartı (teslim alındı / gelmedin / inceleniyor / iade).
class _PastStatus extends StatelessWidget {
  const _PastStatus({required this.order});
  final CustomerOrder order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final ord = o.order;
    return switch (o.status) {
      'delivered' => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: AppColors.ok),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ord.deliveredAt == null ? 'Teslim aldın.' : '${TrTime.locative(ord.deliveredAt!)} teslim aldın.',
                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Bu siparişle ${Fmt.money(ord.savedAmount)} ve ${Fmt.kg(ord.savedKg)} yemek kurtardın.',
              style: AppTextStyles.small.copyWith(color: AppColors.ok, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (o.canRate)
              AppButton(
                label: 'Yemeği ve esnafı puanla',
                icon: Icons.star_rounded,
                onPressed: () => context.push(AppRoutes.rateOrder(o.id)),
              )
            else if (o.rating != null)
              Row(
                children: [
                  Text('Yemek ', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
                  Text(starString(o.rating!.foodScore ?? 0), style: const TextStyle(color: AppColors.secondary)),
                  const SizedBox(width: 16),
                  Text('Esnaf ', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
                  Text(starString(o.rating!.businessScore ?? 0), style: const TextStyle(color: AppColors.secondary)),
                ],
              ),
          ],
        ),
      ),
      'no_show' => NoteBox(
        variant: NoteVariant.error,
        icon: Icons.person_off_rounded,
        text:
            "Teslim aralığında gelmediğin için sipariş 'gelmedi' sayıldı. Ödeme iade edilmez."
            '${o.noShow == null ? '' : '\nGelmeme sayın: ${o.noShow!.count}/${o.noShow!.threshold}'}',
      ),
      'disputed' => const NoteBox(
        icon: Icons.policy_outlined,
        text: 'Dükkânda olduğunu bildirdin ama teslim onaylanmadı. Ekibimiz inceliyor.',
      ),
      _ => NoteBox(
        variant: NoteVariant.ok,
        icon: Icons.currency_exchange_rounded,
        text:
            '${Fmt.money(ord.total)} kartına iade edildi · iade süresi bankana bağlı'
            '${ord.cancelledAt == null ? '' : '\n${kDateTimeDots.format(ord.cancelledAt!.toLocal())}'}',
      ),
    };
  }
}

/// Aktif sipariş gövdesi: teslim kartı, Dükkândayım, bilgi, iptal, Sorun bildir.
class _ActiveBody extends StatelessWidget {
  const _ActiveBody({
    required this.order,
    required this.locating,
    required this.cancelling,
    required this.onCheckIn,
    required this.onCancel,
  });
  final CustomerOrder order;
  final bool locating;
  final bool cancelling;
  final VoidCallback onCheckIn;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final open = o.qrVisible && o.qrToken != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DeliveryCard(order: o, open: open, now: DateTime.now()),
        const SizedBox(height: 12),
        _CheckInSection(order: o, locating: locating, onCheckIn: onCheckIn),
        const SizedBox(height: 12),
        _OrderInfoCard(order: o),
        if (!open && o.cancelDeadline != null) ...[
          const SizedBox(height: 12),
          _CancelSection(order: o, cancelling: cancelling, onCancel: onCancel),
        ],
        const SizedBox(height: 16),
        _ReportLink(order: o),
      ],
    );
  }
}

/// Geçmiş sipariş gövdesi.
class _PastBody extends StatelessWidget {
  const _PastBody({required this.order});
  final CustomerOrder order;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PastStatus(order: order),
        const SizedBox(height: 12),
        _OrderInfoCard(order: order),
        const SizedBox(height: 16),
        _ReportLink(order: order),
      ],
    );
  }
}

/// Teslim kartı: QR + kod (açık) ya da kilitli görünüm.
class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.order, required this.open, required this.now});
  final CustomerOrder order;
  final bool open;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final opensAt = order.qrAvailableAt ?? order.pickupStart;
    final code = order.pinCode ?? '';
    return Container(
      key: Key(open ? 'm7a-qr-open' : 'm7a-qr-locked'),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: open ? AppColors.accent : AppColors.line, width: open ? 2 : 1),
      ),
      child: Column(
        children: [
          if (open) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.radio_button_checked_rounded, size: 16, color: AppColors.ok),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'TESLİM ŞİMDİ · ${TrTime.dative(order.pickupEnd).toUpperCase()} KADAR',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ok),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _QrBox(
              size: 196,
              child: QrImageView(data: order.qrToken!, padding: EdgeInsets.zero),
            ),
            const SizedBox(height: 12),
            _Code4(chars: code.padRight(4).split('').take(4).toList()),
            const SizedBox(height: 12),
            Text(
              "Esnafa QR'ı okut ya da kodu söyle.",
              textAlign: TextAlign.center,
              style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w800),
            ),
          ] else ...[
            _QrBox(
              size: 160,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: .22,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
                      child: QrImageView(data: 'gun-sonu-kilitli', padding: EdgeInsets.zero),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                        child: const Icon(Icons.lock_rounded, color: Colors.white, size: 26),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'QR ${TrTime.locative(opensAt)} açılır',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const _Code4(chars: ['•', '•', '•', '•'], hidden: true),
            const SizedBox(height: 12),
            const Text(
              'Teslim aralığı başlayınca QR ve kod görünür.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMute,
            ),
            if (now.isBefore(opensAt)) ...[
              const SizedBox(height: 4),
              Text(
                'Açılmasına ${TrTime.duration(opensAt.difference(now))} kaldı',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _QrBox extends StatelessWidget {
  const _QrBox({required this.size, required this.child});
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size > 170 ? 14 : 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: const [BoxShadow(color: AppColors.line, spreadRadius: 1)],
      ),
      child: child,
    );
  }
}

class _Code4 extends StatelessWidget {
  const _Code4({required this.chars, this.hidden = false});
  final List<String> chars;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: hidden ? 'Kod gizli' : 'Teslim kodu ${chars.join(' ')}',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < chars.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Container(
              width: 46,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Text(
                chars[i],
                style: AppTextStyles.h1.copyWith(
                  fontSize: 34,
                  color: hidden ? AppColors.disabledFg : AppColors.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderInfoCard extends StatelessWidget {
  const _OrderInfoCard({required this.order});
  final CustomerOrder order;

  Future<void> _call(String phone) => openExternal(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')));

  Future<void> _directions(double lat, double lng) => openExternal(
    Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': '$lat,$lng'}),
    mode: LaunchMode.externalApplication,
  );

  @override
  Widget build(BuildContext context) {
    final o = order.order;
    final business = o.business;
    final branch = o.branch;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              OrderThumb(order: order, size: 44, radius: AppRadius.sm),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${o.listing?.title ?? 'Sipariş'} · ${o.quantity} adet',
                      style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Ödenen ${Fmt.money(o.total)} · ${kDateTimeDots.format(o.createdAt.toLocal())}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (o.bringsContainer) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.recycling_rounded, size: 18, color: AppColors.ok),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Kabını getireceksin, −${Fmt.money(o.containerDiscount)}',
                    style: AppTextStyles.caption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
                  ),
                ),
                if (order.isPaid) const AppBadge('Kabını unutma!', variant: BadgeVariant.accent),
              ],
            ),
          ],
          if (business != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.storefront_rounded, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => context.push(AppRoutes.business(business.id)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          [business.displayName, if (branch != null) branch.name].join(' · '),
                          style: AppTextStyles.small.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (branch != null) Text(branch.address, style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ),
                if (branch?.phone != null && branch!.phone!.trim().isNotEmpty)
                  _RoundAction(icon: Icons.call_rounded, tooltip: 'Ara', onTap: () => _call(branch.phone!)),
                if (branch != null) ...[
                  const SizedBox(width: 6),
                  _RoundAction(
                    icon: Icons.directions_rounded,
                    tooltip: 'Yol tarifi al',
                    onTap: () => _directions(branch.lat, branch.lng),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accentSoft,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: AppColors.primary, size: 20),
        constraints: const BoxConstraints.tightFor(width: 38, height: 38),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

class _ReportLink extends StatelessWidget {
  const _ReportLink({required this.order});
  final CustomerOrder order;

  @override
  Widget build(BuildContext context) {
    final business = order.order.business;
    if (business == null) return const SizedBox.shrink();
    return Center(
      child: TextButton(
        onPressed: () => showReportSheet(
          context,
          targetType: 'business',
          targetId: business.id,
          orderId: order.id,
          subtitle: '${business.displayName} · Sipariş #${order.order.publicCode}',
        ),
        style: TextButton.styleFrom(foregroundColor: AppColors.mute, textStyle: AppTextStyles.link),
        child: const Text('Sorun bildir'),
      ),
    );
  }
}
