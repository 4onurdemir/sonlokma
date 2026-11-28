import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_widgets.dart';

/// E2 · Onay bekleniyor (inceleniyor / reddedildi / onaylandı). Durum `me` oturumundan; 30 sn'de bir yoklar.
class E2OnayBekleniyorScreen extends ConsumerStatefulWidget {
  const E2OnayBekleniyorScreen({super.key});

  @override
  ConsumerState<E2OnayBekleniyorScreen> createState() => _E2OnayBekleniyorScreenState();
}

class _E2OnayBekleniyorScreenState extends ConsumerState<E2OnayBekleniyorScreen> {
  Timer? _poll;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 30), (_) => _refresh(silent: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh({bool silent = false}) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await ref.read(authControllerProvider.notifier).refreshSession();
      ref.invalidate(ownBusinessProvider);
    } on ApiException catch (e) {
      if (!silent) AppSnack.show(e.message);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _fix() async {
    try {
      final b = await ref.read(ownBusinessProvider.future);
      ref.read(registrationDraftProvider.notifier).replace(RegistrationDraft.fromBusiness(b));
      if (mounted) context.push(AppRoutes.merchantRegister);
    } on ApiException catch (e) {
      AppSnack.show(e.message);
    }
  }

  Future<void> _logout() async {
    final ok = await showConfirmDialog(context, title: 'Çıkış yapmak istiyor musun?', confirmLabel: 'Çıkış yap');
    if (ok) await ref.read(authControllerProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(sessionProvider.select((s) => s?.business?.status.value));
    final reason = ref.watch(sessionProvider.select((s) => s?.business?.rejectionReason));
    final name = ref.watch(sessionProvider.select((s) => s?.business?.displayName)) ?? '';

    if (status == 'approved') return _Approved(name: name);

    final rejected = status == 'rejected';
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 24),
            children: [
              // Onay beklerken sekme çubuğu yok: Ayarlar'a (tema, şifre, yasal metinler) tek giriş burası.
              Align(
                alignment: Alignment.centerRight,
                child: Transform.translate(
                  offset: const Offset(10, 0),
                  child: IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: 'Ayarlar',
                    onPressed: () => context.push(AppRoutes.settings),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: IllustrationIcon(
                  rejected ? Icons.report_outlined : Icons.hourglass_top_rounded,
                  variant: rejected ? IllustrationVariant.error : IllustrationVariant.warn,
                ),
              ),
              const SizedBox(height: 16),
              Text(rejected ? 'Başvurun onaylanmadı' : 'Başvurun inceleniyor', style: AppTextStyles.h1),
              const SizedBox(height: 6),
              if (rejected) ...[
                NoteBox(
                  variant: NoteVariant.error,
                  title: 'Gerekçe',
                  text: (reason ?? '').isEmpty ? 'Ekibimiz başvurunu onaylamadı.' : reason!,
                ),
                const SizedBox(height: 16),
                AppButton(label: 'Bilgileri düzelt ve tekrar gönder', icon: Icons.edit_outlined, onPressed: _fix),
              ] else ...[
                Text('Onaylanınca bu ekran kendiliğinden açılacak.', style: AppTextStyles.bodyMute),
                const SizedBox(height: 24),
                const _Timeline(),
              ],
              const SizedBox(height: 16),
              const _SummaryCard(),
              const SizedBox(height: 16),
              if (!rejected) ...[
                AppButton.outline(
                  label: 'Durumu yenile',
                  icon: Icons.refresh_rounded,
                  loading: _refreshing,
                  onPressed: _refresh,
                ),
                const SizedBox(height: 8),
                AppButton.text(label: 'Bilgileri düzenle', icon: Icons.edit_outlined, onPressed: _fix),
              ],
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: _logout,
                  child: Text('Çıkış yap', style: AppTextStyles.small.copyWith(color: AppColors.mute)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Timeline extends ConsumerWidget {
  const _Timeline();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final created = ref.watch(ownBusinessProvider.select((v) => v.value?.createdAt));
    final f = DateFormat('dd.MM.yyyy · HH:mm', 'tr_TR');
    return Column(
      children: [
        _Step(
          state: _StepState.done,
          icon: Icons.check_rounded,
          title: 'Başvuru alındı',
          subtitle: created == null ? null : f.format(created.toLocal()),
        ),
        // Ön kontrolün (levha okuma) sonucu sunucudan esnafa dönmüyor: ayrı "tamamlandı" adımı gösterilmez.
        const _Step(
          state: _StepState.current,
          icon: Icons.more_horiz_rounded,
          title: 'Ekibimiz başvurunu inceliyor',
          subtitle: 'Vergi levhan ve bilgilerin kontrol ediliyor. Genelde birkaç saat sürer.',
        ),
        const _Step(
          state: _StepState.todo,
          icon: Icons.storefront_outlined,
          title: 'Onaylandı, ilan açabilirsin',
          last: true,
        ),
      ],
    );
  }
}

enum _StepState { done, current, todo }

class _Step extends StatelessWidget {
  const _Step({required this.state, required this.icon, required this.title, this.subtitle, this.last = false});
  final _StepState state;
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg) = switch (state) {
      _StepState.done => (AppColors.ok, AppColors.ok, AppColors.onOk),
      _StepState.current => (AppColors.surface, AppColors.secondary, AppColors.secondary),
      _StepState.todo => (AppColors.surface, AppColors.line2, AppColors.mute),
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: border, width: 2),
                    boxShadow: state == _StepState.current
                        ? [BoxShadow(color: AppColors.secondarySoft, spreadRadius: 5)]
                        : null,
                  ),
                  child: Icon(icon, size: 17, color: fg),
                ),
                if (!last)
                  Expanded(
                    child: Container(width: 2, color: state == _StepState.done ? AppColors.ok : AppColors.line2),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20, top: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: switch (state) {
                        _StepState.current => AppColors.secondary,
                        _StepState.todo => AppColors.mute,
                        _ => AppColors.ink,
                      },
                    ),
                  ),
                  if (subtitle != null) Text(subtitle!, style: AppTextStyles.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Başvuru özeti" akordeonu (kapalı başlar).
class _SummaryCard extends ConsumerStatefulWidget {
  const _SummaryCard();

  @override
  ConsumerState<_SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends ConsumerState<_SummaryCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final value = _open ? ref.watch(ownBusinessProvider) : null;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.description_outlined, color: AppColors.heading),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Başvuru özeti', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppColors.mute),
                ],
              ),
            ),
          ),
          if (value != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: AsyncView(
                value: value,
                onRetry: () => ref.invalidate(ownBusinessProvider),
                loading: const SkeletonRows(count: 2, itemHeight: 40),
                data: (b) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          KvRow('Unvan', b.legalName ?? '—'),
                          KvRow('VKN', b.vkn ?? '—'),
                          KvRow('IBAN', maskIban(b.iban)),
                          KvRow('Şube sayısı', '${b.branches.length}'),
                        ],
                      ),
                    ),
                    if (b.taxPlateUrl != null) ...[
                      const SizedBox(width: 12),
                      ListingThumb(photo: b.taxPlateUrl, width: 48, height: 64, radius: 6),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Approved extends StatelessWidget {
  const _Approved({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 72, AppSpacing.page, 32),
          child: Column(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(color: AppColors.okSoft, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(color: AppColors.ok, shape: BoxShape.circle),
                  child: Icon(Icons.verified_rounded, size: 44, color: AppColors.onOk),
                ),
              ),
              const SizedBox(height: 24),
              Text('İşletmen onaylandı!', style: AppTextStyles.h1, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: Text(
                  '$name artık müşterilerin haritasında. Gün sonunda kalan ürünlerini ekleyerek başla.',
                  style: AppTextStyles.bodyMute,
                  textAlign: TextAlign.center,
                ),
              ),
              const Spacer(),
              AppButton(
                label: 'İlan oluştur',
                icon: Icons.add_rounded,
                onPressed: () => context.push(AppRoutes.merchantListingNew),
              ),
              const SizedBox(height: 8),
              AppButton.text(label: 'Ana sayfaya git', onPressed: () => context.go(AppRoutes.merchantHome)),
            ],
          ),
        ),
      ),
    );
  }
}
