import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_info.dart';
import '../../../../core/config/env.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/launch.dart';
import '../../../../core/widgets/stat_widgets.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/widgets/legal_texts.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../orders/providers/orders_providers.dart' show ordersTabProvider;
import '../../providers/profile_providers.dart';

/// M11 · Profil + tasarruf sayacı. Tasarım: mobil-ekranlar.html #m11.
class M11ProfilScreen extends ConsumerWidget {
  const M11ProfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(sessionProvider.select((s) => s?.user.name ?? ''));
    final email = ref.watch(sessionProvider.select((s) => s?.user.email ?? ''));
    final avatarUrl = ref.watch(sessionProvider.select((s) => s?.user.avatarUrl));
    final addressSummary = ref.watch(
      addressesProvider.select((v) {
        final list = v.value;
        if (list == null) return 'Ev, İş';
        return list.isEmpty ? 'Adres ekle' : list.map((a) => a.label.label).toSet().join(', ');
      }),
    );

    return Scaffold(
      body: Column(
        children: [
          _ProfileHeader(
            name: name,
            email: email,
            avatarUrl: avatarUrl,
            onAvatarTap: () => context.push(AppRoutes.settings),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(savingsProvider);
                ref.invalidate(addressesProvider);
                try {
                  await ref.read(savingsProvider.future);
                } catch (_) {
                  // Kart kendi hata durumunu gösterir.
                }
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 14, AppSpacing.page, 24),
                children: [
                  const SavingsCard(),
                  const SizedBox(height: 12),
                  AppListCard(
                    children: [
                      AppListTile(
                        leading: Icons.insights_rounded,
                        title: 'Analitiğim',
                        onTap: () => context.push(AppRoutes.myAnalytics),
                      ),
                      AppListTile(
                        leading: Icons.home_work_outlined,
                        title: 'Adreslerim',
                        subtitle: addressSummary,
                        onTap: () => context.push(AppRoutes.addresses),
                      ),
                      AppListTile(
                        leading: Icons.history_rounded,
                        title: 'Sipariş geçmişi',
                        onTap: () {
                          ref.read(ordersTabProvider.notifier).set(1); // M7 "Geçmiş" sekmesi
                          context.go(AppRoutes.orders);
                        },
                      ),
                      AppListTile(
                        leading: Icons.settings_outlined,
                        title: 'Ayarlar',
                        subtitle: 'Profil fotoğrafı, ad, şifre, tema',
                        onTap: () => context.push(AppRoutes.settings),
                      ),
                      AppListTile(
                        leading: Icons.help_outline_rounded,
                        title: 'Yardım ve iletişim',
                        onTap: () => _showHelp(context),
                      ),
                      AppListTile(
                        leading: Icons.description_outlined,
                        title: 'Kullanım koşulları / KVKK',
                        onTap: () => _showTerms(context),
                      ),
                      _LogoutTile(onTap: () => _logout(context, ref)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Çıkış yapmak istiyor musun?',
      confirmLabel: 'Çıkış yap',
      icon: Icons.logout_rounded,
    );
    if (!ok) return;
    await ref.read(authControllerProvider.notifier).logout();
  }

  void _showHelp(BuildContext context) {
    showAppSheet<void>(
      context,
      title: 'Yardım ve iletişim',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Siparişinle ilgili bir sorun mu var? Sipariş detayından esnafı ya da ilanı raporlayabilirsin. '
            'Diğer her konuda bize e-posta ile ulaş.',
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 16),
          AppButton(
            label: AppEnv.supportEmail,
            icon: Icons.mail_outline_rounded,
            variant: AppButtonVariant.tonal,
            onPressed: () => openExternal(Uri(scheme: 'mailto', path: AppEnv.supportEmail)),
          ),
        ],
      ),
    );
  }

  void _showTerms(BuildContext context) {
    showAppSheet<void>(
      context,
      title: 'Kullanım koşulları / KVKK',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${AppInfo.name} bir hackathon demosudur; işletmelerin gün sonunda kalan yemeklerini indirimli satmasına '
            'aracılık eder. Ödeme taklittir ve teslime kadar emanette tutulur. Konumun yalnız yakındaki ilanları göstermek '
            've teslim noktasında check-in için kullanılır. Kişisel verilerin 6698 sayılı KVKK kapsamında işlenir; hesabını '
            'silmek ya da verilerini istemek için ${AppEnv.supportEmail} adresine yazabilirsin.',
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'KVKK aydınlatma metni',
            icon: Icons.privacy_tip_outlined,
            variant: AppButtonVariant.tonal,
            onPressed: () => showLegalSheet(context, LegalDoc.kvkk),
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Kullanım koşulları',
            icon: Icons.description_outlined,
            variant: AppButtonVariant.tonal,
            onPressed: () => showLegalSheet(context, LegalDoc.terms),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, required this.email, this.avatarUrl, required this.onAvatarTap});
  final String name;
  final String email;
  final String? avatarUrl;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Container(
        width: double.infinity,
        color: AppColors.primary,
        padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 6, 18, 20),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: 'Ayarlar',
              child: InkWell(
                key: const Key('profile-avatar'),
                customBorder: const CircleBorder(),
                onTap: onAvatarTap,
                child: UserAvatar(name: name, url: avatarUrl),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: AppTextStyles.tabHead.copyWith(fontSize: 22),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    email,
                    style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: .78)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoutTile extends StatelessWidget {
  const _LogoutTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.err, size: 22),
            const SizedBox(width: 12),
            Text(
              'Çıkış yap',
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.err),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tasarruf sayacı kartı (bakır, ekranın kahramanı). "Bu ay" | "Tüm zamanlar".
class SavingsCard extends ConsumerStatefulWidget {
  const SavingsCard({super.key});

  @override
  ConsumerState<SavingsCard> createState() => _SavingsCardState();
}

class _SavingsCardState extends ConsumerState<SavingsCard> {
  bool _allTime = false;

  static const _white85 = Color(0xD9FFFFFF);
  static const _highlight = Color(0xFFFFE3C4);

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(savingsProvider);
    return value.when(
      skipLoadingOnRefresh: true,
      loading: () => const Skeleton(height: 196, radius: AppRadius.lg),
      error: (e, _) => _SavingsFrame(
        child: Column(
          children: [
            const Text(
              'Bir şeyler ters gitti.',
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            AppButton(
              label: 'Tekrar dene',
              icon: Icons.refresh_rounded,
              variant: AppButtonVariant.tonal,
              size: AppButtonSize.medium,
              expand: false,
              onPressed: () => ref.invalidate(savingsProvider),
            ),
          ],
        ),
      ),
      data: (s) {
        final t = _allTime ? s.allTime : s.month;
        if (s.allTime.isEmpty) {
          return _SavingsFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Henüz yemek kurtarmadın. İlk siparişinle sayaç başlar.',
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                    height: 1.25,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: 'Yemek keşfet',
                  icon: Icons.explore_rounded,
                  size: AppButtonSize.medium,
                  onPressed: () => context.go(AppRoutes.discover),
                ),
              ],
            ),
          );
        }
        const hl = TextStyle(fontWeight: FontWeight.w800, color: _highlight);
        return _SavingsFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 190,
                    child: AppSegmented<bool>(
                      compact: true,
                      background: Colors.white.withValues(alpha: .16),
                      options: const [(false, 'Bu ay'), (true, 'Tüm zamanlar')],
                      value: _allTime,
                      onChanged: (v) => setState(() => _allTime = v),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Nasıl hesaplanıyor?',
                    onPressed: _showInfo,
                    icon: const Icon(Icons.info_outline_rounded, color: _white85),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: _allTime ? 'Bugüne kadar ' : 'Bu ay '),
                    TextSpan(text: Fmt.money(t.savedAmount), style: hl),
                    const TextSpan(text: ' ve '),
                    TextSpan(text: Fmt.kg(t.savedKg), style: hl),
                    const TextSpan(text: ' yemek kurtardın.'),
                  ],
                ),
                style: const TextStyle(
                  fontFamily: AppFonts.display,
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                  height: 1.25,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _SavingsBox(Fmt.money(t.savedAmount), 'tasarruf')),
                  const SizedBox(width: 8),
                  Expanded(child: _SavingsBox(Fmt.kg(t.savedKg), 'yemek')),
                  const SizedBox(width: 8),
                  Expanded(child: _SavingsBox('${t.containers}', 'plastik kap')),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showInfo() {
    showAppSheet<void>(
      context,
      title: 'Nasıl hesaplanıyor?',
      child: Text(
        'Tasarruf = eski fiyat − ödediğin tutar. Kilo, ürün kategorisine göre tahmini ağırlıktır. Plastik kap, '
        "'kabımı getireceğim' dediğin ve teslim aldığın siparişlerin sayısıdır.",
        style: AppTextStyles.body,
      ),
    );
  }
}

class _SavingsFrame extends StatelessWidget {
  const _SavingsFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: child,
    );
  }
}

class _SavingsBox extends StatelessWidget {
  const _SavingsBox(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w800,
                fontSize: 19,
                color: Colors.white,
              ),
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 11, color: _SavingsCardState._white85)),
        ],
      ),
    );
  }
}
