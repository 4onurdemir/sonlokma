import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_widgets.dart';

/// VKN: 10 rakam + kontrol hanesi.
bool isValidVkn(String v) {
  if (!RegExp(r'^\d{10}$').hasMatch(v)) return false;
  final d = v.split('').map(int.parse).toList();
  var sum = 0;
  for (var i = 0; i < 9; i++) {
    final tmp = (d[i] + 10 - (i + 1)) % 10;
    sum += tmp == 9 ? 9 : (tmp * (1 << (10 - (i + 1)))) % 9;
  }
  return (10 - sum % 10) % 10 == d[9];
}

/// TR IBAN: TR + 24 rakam, mod-97.
bool isValidIban(String raw) {
  final s = raw.replaceAll(' ', '').toUpperCase();
  if (!RegExp(r'^TR\d{24}$').hasMatch(s)) return false;
  final moved = s.substring(4) + s.substring(0, 4);
  final digits = moved.split('').map((c) => RegExp(r'\d').hasMatch(c) ? c : '${c.codeUnitAt(0) - 55}').join();
  var rem = 0;
  for (final ch in digits.split('')) {
    rem = (rem * 10 + int.parse(ch)) % 97;
  }
  return rem == 1;
}

/// IBAN girişini "TR12 3456 …" biçiminde tutar.
class _IbanFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var raw = newValue.text.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');
    if (raw.startsWith('TR')) raw = raw.substring(2);
    raw = raw.replaceAll(RegExp(r'\D'), '');
    if (raw.length > 24) raw = raw.substring(0, 24);
    final all = 'TR$raw';
    final buf = StringBuffer();
    for (var i = 0; i < all.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(all[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// E1 · İşletme kaydı (3 adım: İşletme · Belgeler · Şubeler) → "Başvuruyu gönder" → E2.
/// Reddedilen başvuruda (E2 "Bilgileri düzelt") taslak dolu gelir, gönderim PATCH + şube uçlarıyla yapılır.
class E1IsletmeKaydiScreen extends ConsumerStatefulWidget {
  const E1IsletmeKaydiScreen({super.key});

  @override
  ConsumerState<E1IsletmeKaydiScreen> createState() => _E1IsletmeKaydiScreenState();
}

class _E1IsletmeKaydiScreenState extends ConsumerState<E1IsletmeKaydiScreen> {
  static const _step0Fields = {'display_name', 'legal_name', 'vkn', 'iban'};

  late final RegistrationDraft _initial = ref.read(registrationDraftProvider);
  late final _display = TextEditingController(text: _initial.displayName);
  late final _legal = TextEditingController(text: _initial.legalName);
  late final _vkn = TextEditingController(text: _initial.vkn);
  late final _iban = TextEditingController(
    text: _initial.iban.isEmpty
        ? ''
        : _IbanFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: _initial.iban)).text,
  );

  int _step = 0;
  bool _loading = false;
  Map<String, String> _errors = const {};

  @override
  void dispose() {
    for (final c in [_display, _legal, _vkn, _iban]) {
      c.dispose();
    }
    super.dispose();
  }

  RegistrationDraftNotifier get _draft => ref.read(registrationDraftProvider.notifier);

  void _sync() => _draft.update(
    (d) => d.copyWith(displayName: _display.text, legalName: _legal.text, vkn: _vkn.text, iban: _iban.text),
  );

  Map<String, String> _validateStep(int step) {
    final d = ref.read(registrationDraftProvider);
    final e = <String, String>{};
    if (step == 0) {
      final display = _display.text.trim(), legal = _legal.text.trim(), vkn = _vkn.text.trim();
      if (display.length < 2 || display.length > 120) e['display_name'] = 'Müşterilerin göreceği işletme adını yaz.';
      if (legal.length < 2 || legal.length > 150) e['legal_name'] = 'Vergi levhasındaki unvanı yaz.';
      if (vkn.length != 10) {
        e['vkn'] = 'Vergi kimlik numarası 10 haneli olmalı.';
      } else if (!isValidVkn(vkn)) {
        e['vkn'] = 'Vergi kimlik numarası geçersiz.';
      }
      if (!isValidIban(_iban.text)) e['iban'] = 'Geçerli bir TR IBAN yaz.';
    } else if (step == 1) {
      if (!d.hasTaxPlate) e['tax_plate'] = 'Vergi levhası fotoğrafı gerekli.';
    } else {
      if (d.branches.isEmpty) e['branches'] = 'En az bir şube ekle.';
    }
    return e;
  }

  void _next() {
    FocusScope.of(context).unfocus();
    _sync();
    final e = _validateStep(_step);
    setState(() => _errors = e);
    if (e.isNotEmpty) return;
    if (_step < 2) {
      setState(() => _step++);
    } else {
      _submit();
    }
  }

  Future<void> _back() async {
    if (_step > 0) {
      setState(() {
        _step--;
        _errors = const {};
      });
      return;
    }
    if (context.canPop()) {
      context.pop();
      return;
    }
    final ok = await showConfirmDialog(context, title: 'Çıkış yapmak istiyor musun?', confirmLabel: 'Çıkış yap');
    if (ok) await ref.read(authControllerProvider.notifier).logout();
  }

  Future<void> _submit() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Başvuruyu gönder',
      message: 'Bilgilerin doğrulamaya gönderilecek. Onaylanana kadar ilan açamazsın.',
      confirmLabel: 'Gönder',
    );
    if (!ok || !mounted) return;
    setState(() => _loading = true);
    final repo = ref.read(merchantRepositoryProvider);
    final d = ref.read(registrationDraftProvider);
    try {
      if (d.editingExisting) {
        await repo.updateBusiness(d.toRegistration());
        // Önce ekle/güncelle, sonra sil: tek şube değiştirilirken sunucu `last_branch` (409) dönmesin.
        for (final b in d.branches) {
          if (b.serverId == null) {
            await repo.createBranch(b);
          } else {
            await repo.updateBranch(b.serverId!, b);
          }
        }
        for (final id in d.removedBranchIds) {
          await repo.deleteBranch(id);
        }
      } else {
        await repo.registerBusiness(d.toRegistration());
      }
      try {
        await ref.read(authControllerProvider.notifier).refreshSession();
      } on ApiException {
        // Oturum tazelenemese de E2 kendi yoklamasını yapar.
      }
      _draft.reset();
      ref.invalidate(ownBusinessProvider);
      if (mounted) context.go(AppRoutes.merchantPending);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (e.fieldErrors.isEmpty) {
        AppSnack.show(e.message);
        return;
      }
      final keys = e.fieldErrors.keys;
      final step = keys.any(_step0Fields.contains) ? 0 : (keys.any((k) => k == 'tax_plate') ? 1 : 2);
      setState(() {
        _errors = {
          ...e.fieldErrors,
          if (step == 2 && !e.fieldErrors.containsKey('branches')) 'branches': e.fieldErrors.values.first,
        };
        _step = step;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Geri', onPressed: _back),
          title: const Text('İşletme kaydı'),
          actions: [
            Center(
              child: Text('${_step + 1}/3', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700)),
            ),
            // İşletme kaydı bitmeden sekme çubuğu yok: Ayarlar'a tek giriş burası (form durumu korunur).
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Ayarlar',
              onPressed: () => context.push(AppRoutes.settings),
            ),
            const SizedBox(width: 4),
          ],
        ),
        bottomNavigationBar: _BottomButton(
          label: _step == 2 ? 'Başvuruyu gönder' : 'Devam',
          icon: _step == 2 ? Icons.send_rounded : null,
          loading: _loading,
          onPressed: _next,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 10),
              child: _StepBar(step: _step),
            ),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 24),
                child: switch (_step) {
                  0 => _BusinessStep(
                    display: _display,
                    legal: _legal,
                    vkn: _vkn,
                    iban: _iban,
                    ibanFormatter: _IbanFormatter(),
                    errors: _errors,
                  ),
                  1 => _DocumentStep(error: _errors['tax_plate']),
                  _ => _BranchesStep(error: _errors['branches']),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepBar extends StatelessWidget {
  const _StepBar({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['İşletme', 'Belgeler', 'Şubeler'];
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= step ? AppColors.heading : AppColors.line2,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Text(
                  labels[i],
                  style: AppTextStyles.tiny.copyWith(
                    fontWeight: FontWeight.w700,
                    color: i == step ? AppColors.heading : AppColors.mute,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _BottomButton extends StatelessWidget {
  const _BottomButton({required this.label, required this.onPressed, this.icon, this.loading = false});
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
      child: AppButton(label: label, icon: icon, loading: loading, onPressed: onPressed),
    );
  }
}

// ---------------- Adım 1 ----------------

class _BusinessStep extends ConsumerWidget {
  const _BusinessStep({
    required this.display,
    required this.legal,
    required this.vkn,
    required this.iban,
    required this.ibanFormatter,
    required this.errors,
  });

  final TextEditingController display;
  final TextEditingController legal;
  final TextEditingController vkn;
  final TextEditingController iban;
  final TextInputFormatter ibanFormatter;
  final Map<String, String> errors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logo = ref.watch(registrationDraftProvider.select((d) => d.logoPath ?? d.logoUrl));
    final cover = ref.watch(registrationDraftProvider.select((d) => d.coverPath ?? d.coverUrl));
    final notifier = ref.read(registrationDraftProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Tabela adı',
          controller: display,
          hint: 'Ör. Lale Pastanesi',
          textCapitalization: TextCapitalization.words,
          errorText: errors['display_name'],
        ),
        const SizedBox(height: 6),
        const HintLine('Müşteriler seni bu adla görür; resmi unvan görünmez.', icon: Icons.visibility_outlined),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                GestureDetector(
                  key: const ValueKey('pick-logo'),
                  onTap: () async {
                    final p = await pickPhoto(context, ref, title: 'Logo');
                    if (p != null) notifier.update((d) => d.copyWith(logoPath: p));
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ListenableBuilder(
                        listenable: display,
                        builder: (_, _) => BusinessLogo(name: display.text, url: logo, size: 84),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.heading,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.background, width: 2),
                          ),
                          child: Icon(Icons.edit_rounded, size: 15, color: AppColors.onHeading),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Logo',
                  style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  cover == null
                      ? UploadBox(
                          label: 'İşletme görseli ekle',
                          icon: Icons.add_photo_alternate_outlined,
                          onTap: () async {
                            final p = await pickPhoto(context, ref, title: 'İşletme görseli');
                            if (p != null) notifier.update((d) => d.copyWith(coverPath: p));
                          },
                        )
                      : GestureDetector(
                          onTap: () async {
                            final p = await pickPhoto(context, ref, title: 'İşletme görseli');
                            if (p != null) notifier.update((d) => d.copyWith(coverPath: p));
                          },
                          child: ListingThumb(photo: cover, height: 84, radius: 14),
                        ),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      text: 'Kapak ',
                      children: [
                        TextSpan(
                          text: '(isteğe bağlı)',
                          style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Resmi unvan',
          controller: legal,
          hint: 'Ör. Lale Pastacılık Gıda Ltd. Şti.',
          errorText: errors['legal_name'],
          inputFormatters: [LengthLimitingTextInputFormatter(150)],
        ),
        const SizedBox(height: 6),
        const HintLine('Vergi levhasındakiyle aynı yaz.'),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Vergi kimlik numarası',
          controller: vkn,
          keyboardType: TextInputType.number,
          errorText: errors['vkn'],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'IBAN',
          controller: iban,
          hint: 'TR00 0000 0000 0000 0000 0000 00',
          keyboardType: TextInputType.number,
          errorText: errors['iban'],
          inputFormatters: [ibanFormatter],
        ),
        const SizedBox(height: 6),
        const HintLine(
          'Hesap sahibi, unvanla aynı olmalı. Satış bedelleri bu hesaba aktarılır.',
          icon: Icons.info_outline_rounded,
        ),
      ],
    );
  }
}

// ---------------- Adım 2 ----------------

class _DocumentStep extends ConsumerWidget {
  const _DocumentStep({this.error});
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(registrationDraftProvider.select((d) => d.taxPlatePath ?? d.taxPlateUrl));
    final notifier = ref.read(registrationDraftProvider.notifier);
    Future<void> pick() async {
      final p = await pickPhoto(context, ref, title: 'Vergi levhası');
      if (p != null) notifier.update((d) => d.copyWith(taxPlatePath: p));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Vergi levhası', style: AppTextStyles.h3),
        const SizedBox(height: 16),
        if (path == null)
          UploadBox(
            key: const ValueKey('pick-tax-plate'),
            label: 'Vergi levhasının fotoğrafını çek',
            icon: Icons.document_scanner_outlined,
            height: 146,
            error: error != null,
            onTap: pick,
          )
        else
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ListingThumb(photo: path, width: 110, height: 146, radius: 6),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppBadge('Yüklendi', variant: BadgeVariant.ok, icon: Icons.check_circle_rounded),
                      const SizedBox(height: 8),
                      Text(
                        path.split('/').last,
                        style: AppTextStyles.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      AppButton.outline(label: 'Değiştir', size: AppButtonSize.small, onPressed: pick),
                      AppButton(
                        label: 'Kaldır',
                        variant: AppButtonVariant.text,
                        size: AppButtonSize.small,
                        onPressed: () => notifier.update((d) => d.copyWith(clearTaxPlate: true)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (error != null) ...[const SizedBox(height: 6), HintLine(error!, icon: Icons.error_rounded, error: true)],
        const SizedBox(height: 16),
        for (final t in const ['Levhanın tamamı görünsün', 'Yazılar okunaklı olsun', 'Parlama olmasın'])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(Icons.check_rounded, size: 18, color: AppColors.ok),
                const SizedBox(width: 8),
                Text(t, style: AppTextStyles.small),
              ],
            ),
          ),
        const SizedBox(height: 8),
        const NoteBox(
          icon: Icons.auto_awesome_outlined,
          text: 'Levhanı yapay zekâ ile okuyup girdiğin VKN ve unvanla karşılaştırıyoruz; son onayı ekibimiz verir.',
        ),
      ],
    );
  }
}

// ---------------- Adım 3 ----------------

class _BranchesStep extends ConsumerWidget {
  const _BranchesStep({this.error});
  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = ref.watch(registrationDraftProvider.select((d) => d.branches));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const NoteBox(text: 'Tek şuben varsa bir konum eklemen yeterli.'),
        for (final b in branches) ...[
          const SizedBox(height: 16),
          _BranchCard(branch: b, canDelete: branches.length > 1),
        ],
        const SizedBox(height: 16),
        AppButton.outline(
          label: 'Şube ekle',
          icon: Icons.add_rounded,
          onPressed: () => context.push(AppRoutes.merchantBranchNew),
        ),
        if (error != null) ...[const SizedBox(height: 6), HintLine(error!, icon: Icons.error_rounded, error: true)],
      ],
    );
  }
}

class _BranchCard extends ConsumerWidget {
  const _BranchCard({required this.branch, required this.canDelete});
  final BranchInput branch;
  final bool canDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = branch;
    return AppCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MapPreview(lat: b.lat, lng: b.lng),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.name, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(b.address, style: AppTextStyles.caption),
                  if ((b.phone ?? '').isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.call_outlined, size: 15, color: AppColors.mute),
                        const SizedBox(width: 6),
                        Text(b.phone!, style: AppTextStyles.caption.copyWith(color: AppColors.ink)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      AppButton(
                        label: 'Düzenle',
                        icon: Icons.edit_outlined,
                        variant: AppButtonVariant.tonal,
                        size: AppButtonSize.small,
                        expand: false,
                        onPressed: () => context.push(AppRoutes.merchantBranchEdit(b.localId)),
                      ),
                      const SizedBox(width: 8),
                      AppButton(
                        label: 'Sil',
                        icon: Icons.delete_outline_rounded,
                        variant: AppButtonVariant.text,
                        size: AppButtonSize.small,
                        expand: false,
                        onPressed: () async {
                          if (!canDelete) {
                            AppSnack.show('En az bir şube kalmalı.');
                            return;
                          }
                          final ok = await showConfirmDialog(
                            context,
                            title: 'Bu şubeyi silmek istiyor musun?',
                            confirmLabel: 'Sil',
                            danger: true,
                          );
                          if (ok) ref.read(registrationDraftProvider.notifier).removeBranch(b.localId);
                        },
                      ),
                    ],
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
