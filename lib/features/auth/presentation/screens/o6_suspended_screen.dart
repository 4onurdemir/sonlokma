import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/env.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/launch.dart';
import '../../../../core/widgets/widgets.dart';
import '../../providers/auth_providers.dart';
import '../widgets/auth_page.dart';

/// O6 Hesap askıda / kapatıldı. Yalnız çıkış.
class O6SuspendedScreen extends ConsumerWidget {
  const O6SuspendedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocked = ref.watch(authControllerProvider.select((s) => s.effectiveBlocked));
    final banned = blocked?.banned ?? false;
    final reason = blocked?.reason;

    return PopScope(
      canPop: false,
      child: AuthPage(
        topPadding: 60,
        bottom: AppButton(
          label: 'Çıkış yap',
          icon: Icons.logout_rounded,
          variant: AppButtonVariant.outline,
          onPressed: () => ref.read(authControllerProvider.notifier).logout(),
        ),
        children: [
          IllustrationIcon(
            banned ? Icons.block_rounded : Icons.person_off_outlined,
            variant: IllustrationVariant.error,
          ),
          AuthHeading(
            title: banned ? 'Hesabın kapatıldı' : 'Hesabın askıya alındı',
            subtitle: banned
                ? 'Bu hesapla artık sipariş veremez ve ilanlara göz atamazsın.'
                : 'Askı sürerken sipariş veremez ve ilanlara göz atamazsın.',
          ),
          if (reason != null && reason.isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('NEDEN', style: AppTextStyles.overline),
                    const SizedBox(height: 6),
                    Text(reason, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          GestureDetector(
            onTap: () => openExternal(Uri(scheme: 'mailto', path: AppEnv.supportEmail)),
            child: const NoteBox(
              icon: Icons.support_agent_rounded,
              text: 'Bir hata olduğunu düşünüyorsan bize yaz: ${AppEnv.supportEmail}',
            ),
          ),
        ],
      ),
    );
  }
}
