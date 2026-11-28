import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/env.dart';
import '../../../../core/models/domain.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../discover/providers/discover_providers.dart' show businessRulesProvider;
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_widgets.dart';

/// E9 · İşletmem: işletme kartı, işletme bilgileri (E9.a), müşteri gözüyle profil önizleme, şubeler (E1.a ile
/// ekle/düzenle/sil), unvan/VKN/IBAN (salt okunur), ayarlar, çıkış.
class E9IsletmemScreen extends ConsumerWidget {
  const E9IsletmemScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(ownBusinessProvider);
    return Scaffold(
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(ownBusinessProvider),
        loading: const Column(
          children: [
            TabHeader(title: 'İşletmem'),
            Padding(padding: EdgeInsets.all(AppSpacing.page), child: SkeletonRows(count: 3)),
          ],
        ),
        data: (b) => _Body(business: b),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.business});
  final OwnBusiness business;

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(context, title: 'Çıkış yapmak istiyor musun?', confirmLabel: 'Çıkış yap');
    if (ok) await ref.read(authControllerProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = business;
    final first = b.branches.firstOrNull;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Header(business: b),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 14, AppSpacing.page, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppListCard(
                children: [
                  AppListTile(
                    leading: Icons.storefront_outlined,
                    title: 'İşletme bilgileri',
                    subtitle: 'Tabela adı, logo, kapak görseli, açıklama',
                    onTap: () => context.push(AppRoutes.merchantBusinessEdit),
                  ),
                  AppListTile(
                    leading: Icons.visibility_outlined,
                    title: 'Müşterinin gördüğü profil',
                    subtitle: 'Önizleme (salt okunur)',
                    onTap: () => showAppSheet<void>(
                      context,
                      title: 'Müşterinin gördüğü profil',
                      child: _ProfilePreview(business: b),
                    ),
                  ),
                  AppListTile(
                    leading: Icons.place_outlined,
                    title: 'Şubeler',
                    subtitle: first == null
                        ? 'Şube yok'
                        : [
                            first.name,
                            ?first.phone,
                            if (b.branches.length > 1) '+${b.branches.length - 1}',
                          ].join(' · '),
                    onTap: () => showAppSheet<void>(
                      context,
                      title: 'Şubeler',
                      child: _BranchList(
                        branches: b.branches,
                        // Sheet kapanır, form E9'un üstüne açılır (`extra: true` → doğrudan şube uçları).
                        onEdit: (br) {
                          Navigator.of(context, rootNavigator: true).pop();
                          context.push(AppRoutes.merchantBranchEdit(br.id), extra: true);
                        },
                        onAdd: () {
                          Navigator.of(context, rootNavigator: true).pop();
                          context.push(AppRoutes.merchantBranchNew, extra: true);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KvRow('Unvan', b.legalName ?? '—'),
                    KvRow('VKN', b.vkn ?? '—'),
                    KvRow('IBAN', maskIban(b.iban)),
                    const SizedBox(height: 6),
                    const Text(
                      'Unvan, VKN ve IBAN değişikliği yeniden onay gerektirir; destekle iletişime geç.',
                      style: AppTextStyles.tiny,
                    ),
                    InkWell(
                      onTap: () => launchUrl(Uri(scheme: 'mailto', path: AppEnv.supportEmail)),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(AppEnv.supportEmail, style: AppTextStyles.link),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppListCard(
                children: [
                  AppListTile(
                    leading: Icons.settings_outlined,
                    title: 'Ayarlar',
                    subtitle: 'Profil fotoğrafı, şifre, tema',
                    onTap: () => context.push(AppRoutes.settings),
                  ),
                  AppListTile(
                    leading: Icons.help_outline_rounded,
                    title: 'Yardım',
                    onTap: () => showAppSheet<void>(context, title: 'Yardım', child: const _HelpText()),
                  ),
                  AppListTile(
                    leading: Icons.description_outlined,
                    title: 'Koşullar',
                    onTap: () => showAppSheet<void>(context, title: 'Koşullar', child: const _TermsText()),
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: AppColors.err),
                    title: Text(
                      'Çıkış yap',
                      style: AppTextStyles.body.copyWith(color: AppColors.err, fontWeight: FontWeight.w700),
                    ),
                    onTap: () => _logout(context, ref),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.business});
  final OwnBusiness business;

  @override
  Widget build(BuildContext context) {
    final b = business;
    final approved = b.business.status.value == 'approved';
    final rating = b.business.rating;
    return TabHeader(
      title: '',
      bottom: Row(
        children: [
          BusinessLogo(name: b.displayName, url: b.business.logoUrl, size: 56, border: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.displayName, style: AppTextStyles.tabHead.copyWith(fontSize: 22)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    AppBadge(
                      approved ? 'Onaylı' : b.business.status.label,
                      variant: approved ? BadgeVariant.okFilled : BadgeVariant.warn,
                      icon: approved ? Icons.verified_rounded : null,
                    ),
                    if (rating != null && rating.count > 0) ...[
                      const SizedBox(width: 6),
                      Text(
                        '★ ${Fmt.rating(rating.average)}',
                        style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ],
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

class _ProfilePreview extends StatelessWidget {
  const _ProfilePreview({required this.business});
  final OwnBusiness business;

  @override
  Widget build(BuildContext context) {
    final b = business.business;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: SizedBox(
            height: 120,
            child: AppImage(
              src: b.coverUrl,
              placeholder: const PhotoPlaceholder(icon: Icons.storefront_rounded, iconSize: 48),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            BusinessLogo(name: b.displayName, url: b.logoUrl, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.displayName, style: AppTextStyles.h3),
                  if (b.rating != null && b.rating!.count > 0)
                    Text(
                      '★ ${Fmt.rating(b.rating!.average)} · ${b.rating!.count} değerlendirme',
                      style: AppTextStyles.caption,
                    ),
                ],
              ),
            ),
          ],
        ),
        if (b.description != null && b.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(b.description!.trim(), style: AppTextStyles.small),
        ],
        const SizedBox(height: 12),
        _BranchList(branches: b.branches),
      ],
    );
  }
}

class _BranchList extends StatelessWidget {
  const _BranchList({required this.branches, this.onEdit, this.onAdd});
  final List<Branch> branches;

  /// Doluysa her şubede "Düzenle" / altta "Şube ekle" çıkar (önizlemede yok).
  final ValueChanged<Branch>? onEdit;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final br in branches) ...[
          AppCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MapPreview(lat: br.lat, lng: br.lng, height: 100),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(br.name, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                        Text(br.address, style: AppTextStyles.caption),
                        if (br.workingHours != null && br.workingHours!.trim().isNotEmpty)
                          Text(br.workingHours!.trim(), style: AppTextStyles.caption),
                        if (br.phone != null) Text(br.phone!, style: AppTextStyles.caption),
                        if (onEdit != null) ...[
                          const SizedBox(height: 8),
                          AppButton.outline(
                            key: ValueKey('edit-branch-${br.id}'),
                            label: 'Düzenle',
                            icon: Icons.edit_outlined,
                            size: AppButtonSize.small,
                            expand: false,
                            onPressed: () => onEdit!(br),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (onAdd != null) AppButton.outline(label: 'Şube ekle', icon: Icons.add_rounded, onPressed: onAdd),
      ],
    );
  }
}

class _HelpText extends StatelessWidget {
  const _HelpText();

  @override
  Widget build(BuildContext context) => const Text(
    'İlanını "İlan oluştur" ile aç, müşteri geldiğinde "Teslim et" sekmesinden QR kodu okut ya da 4 haneli kodu gir. '
    'Teslim edilince ödeme hesabına aktarılmak üzere serbest bırakılır.',
    style: AppTextStyles.body,
  );
}

class _TermsText extends ConsumerWidget {
  const _TermsText();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Oran sunucu ayarı; yüklenmediyse yüzde yazılmaz.
    final rate = ref.watch(businessRulesProvider.select((v) => v.value?.commissionRate));
    return Text(
      'Her satıştan ${rate == null ? '' : '${Fmt.percent(rate)} '}komisyon kesilir. '
      'Teslim aralığında gelmeyen müşterinin ödemesi sana aktarılır. '
      'Alerjen ve son tüketim bilgisini doğru girmek senin sorumluluğunda.',
      style: AppTextStyles.body,
    );
  }
}
