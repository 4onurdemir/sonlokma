import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/config/app_info.dart';
import '../../../../core/config/env.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/widgets/legal_texts.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../guide/guide_controller.dart';
import '../../providers/profile_providers.dart';

/// M12 · Ayarlar (müşteri ve esnaf ortak, tam ekran): profil fotoğrafı, ad, şifre, tema, yasal metinler,
/// destek, sürüm, çıkış, hesabı sil.
class M12AyarlarScreen extends ConsumerWidget {
  const M12AyarlarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (name, email) = ref.watch(sessionProvider.select((s) => (s?.user.name ?? '', s?.user.email ?? '')));
    final isMerchant = ref.watch(sessionProvider.select((s) => s?.isMerchant ?? false));

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, AppSpacing.page, 32),
        children: [
          const _AvatarEditor(),
          const SizedBox(height: 20),
          const _SectionTitle('Hesap'),
          AppListCard(
            children: [
              AppListTile(
                key: const Key('settings-name'),
                leading: Icons.person_outline_rounded,
                title: 'Ad soyad',
                subtitle: name,
                onTap: () => showAppSheet<void>(
                  context,
                  title: 'Ad soyad',
                  child: _NameSheet(initial: name),
                ),
              ),
              AppListTile(leading: Icons.mail_outline_rounded, title: 'E-posta', subtitle: email),
              AppListTile(
                key: const Key('settings-password'),
                leading: Icons.lock_outline_rounded,
                title: 'Şifre değiştir',
                onTap: () => showAppSheet<void>(context, title: 'Şifre değiştir', child: const _PasswordSheet()),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Tema'),
          const _ThemePicker(),
          const SizedBox(height: 20),
          const _SectionTitle('Hakkında'),
          AppListCard(
            children: [
              AppListTile(
                key: const Key('settings-guide'),
                leading: Icons.help_outline_rounded,
                title: 'Nasıl çalışır?',
                subtitle: 'Rehberi tekrar göster',
                onTap: () => _replayGuide(context, ref),
              ),
              AppListTile(
                leading: Icons.privacy_tip_outlined,
                title: 'KVKK Aydınlatma Metni',
                onTap: () => showLegalSheet(context, LegalDoc.kvkk),
              ),
              AppListTile(
                leading: Icons.description_outlined,
                title: 'Kullanım Koşulları',
                onTap: () => showLegalSheet(context, LegalDoc.terms),
              ),
              const AppListTile(
                leading: Icons.support_agent_rounded,
                title: 'Destek',
                subtitle: AppEnv.supportEmail,
                onTap: _mailSupport,
              ),
              AppListTile(
                leading: Icons.info_outline_rounded,
                title: 'Sürüm',
                subtitle: [
                  AppInfo.name,
                  if (AppInfo.version.isNotEmpty) AppInfo.version,
                  '(${AppInfo.buildNumber})',
                ].join(' '),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AppListCard(
            children: [
              _DangerTile(
                key: const Key('settings-logout'),
                icon: Icons.logout_rounded,
                label: 'Çıkış yap',
                onTap: () => _logout(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isMerchant)
            const NoteBox(
              key: Key('settings-merchant-delete-note'),
              icon: Icons.support_agent_rounded,
              text: 'İşletme hesabını silmek için destekle iletişime geç: ${AppEnv.supportEmail}',
            )
          else
            AppListCard(
              children: [
                _DangerTile(
                  key: const Key('settings-delete'),
                  icon: Icons.delete_forever_outlined,
                  label: 'Hesabı sil',
                  onTap: () => showAppSheet<void>(context, title: 'Hesabı sil', child: const _DeleteAccountSheet()),
                ),
              ],
            ),
        ],
      ),
    );
  }

  static Future<void> _mailSupport() async {
    try {
      await launchUrl(Uri(scheme: 'mailto', path: AppEnv.supportEmail));
    } catch (_) {
      AppSnack.show('E-posta uygulaması açılamadı: ${AppEnv.supportEmail}');
    }
  }

  /// Rehber bayraklarını siler ve tanıtımı hemen açar; ipuçları ana ekrana dönünce bir kez daha görünür.
  Future<void> _replayGuide(BuildContext context, WidgetRef ref) async {
    await ref.read(guideControllerProvider.notifier).reset();
    if (context.mounted) unawaited(context.push(AppRoutes.introReplay));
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
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(text.toUpperCase(), style: AppTextStyles.overline),
    );
  }
}

class _DangerTile extends StatelessWidget {
  const _DangerTile({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: AppColors.err, size: 22),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700, color: AppColors.err),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Profil fotoğrafı ----------------

class _AvatarEditor extends ConsumerStatefulWidget {
  const _AvatarEditor();

  @override
  ConsumerState<_AvatarEditor> createState() => _AvatarEditorState();
}

enum _AvatarAction { camera, gallery, remove }

class _AvatarEditorState extends ConsumerState<_AvatarEditor> {
  static const double _size = 104;
  bool _busy = false;

  Future<void> _openSheet(bool hasPhoto) async {
    if (_busy) return;
    final action = await showAppSheet<_AvatarAction>(
      context,
      title: 'Profil fotoğrafı',
      child: AppListCard(
        children: [
          Builder(
            builder: (context) => AppListTile(
              leading: Icons.photo_camera_outlined,
              title: 'Fotoğraf çek',
              showChevron: false,
              onTap: () => Navigator.of(context).pop(_AvatarAction.camera),
            ),
          ),
          Builder(
            builder: (context) => AppListTile(
              leading: Icons.photo_library_outlined,
              title: 'Galeriden seç',
              showChevron: false,
              onTap: () => Navigator.of(context).pop(_AvatarAction.gallery),
            ),
          ),
          if (hasPhoto)
            Builder(
              builder: (context) => AppListTile(
                leading: Icons.delete_outline_rounded,
                title: 'Fotoğrafı kaldır',
                showChevron: false,
                onTap: () => Navigator.of(context).pop(_AvatarAction.remove),
              ),
            ),
        ],
      ),
    );
    if (action == null || !mounted) return;

    final auth = ref.read(authControllerProvider.notifier);
    if (action == _AvatarAction.remove) {
      await _run(auth.removeAvatar, 'Profil fotoğrafın kaldırıldı.');
      return;
    }
    String? path;
    try {
      path = await ref
          .read(avatarPickerProvider)
          .pick(action == _AvatarAction.camera ? ImageSource.camera : ImageSource.gallery);
    } on PlatformException {
      // Kamera/galeri izni reddedildi ya da seçici açılamadı: sessizce vazgeç.
      return;
    }
    if (path == null || !mounted) return; // kullanıcı vazgeçti
    final picked = path;
    await _run(() => auth.uploadAvatar(picked), 'Profil fotoğrafın güncellendi.');
  }

  Future<void> _run(Future<void> Function() call, String success) async {
    setState(() => _busy = true);
    try {
      await call();
      AppSnack.show(success);
    } on ApiException catch (e) {
      AppSnack.show(e.field('avatar') ?? e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (name, url) = ref.watch(sessionProvider.select((s) => (s?.user.name ?? '', s?.user.avatarUrl)));
    final hasPhoto = url != null && url.isNotEmpty;

    return Center(
      child: Semantics(
        button: true,
        label: 'Profil fotoğrafını değiştir',
        child: InkWell(
          key: const Key('settings-avatar'),
          customBorder: const CircleBorder(),
          onTap: () => _openSheet(hasPhoto),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: SizedBox(
              width: _size,
              height: _size,
              child: Stack(
                children: [
                  UserAvatar(name: name, url: url, size: _size),
                  if (_busy)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: AppColors.scrim, shape: BoxShape.circle),
                        child: Center(
                          child: SizedBox(
                            width: 30,
                            height: 30,
                            child: CircularProgressIndicator(
                              key: const Key('settings-avatar-progress'),
                              strokeWidth: 3,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.background, width: 2),
                      ),
                      child: Icon(Icons.photo_camera_rounded, size: 16, color: AppColors.onPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Tema ----------------

class _ThemePicker extends ConsumerWidget {
  const _ThemePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(themeModeProvider.select((m) => m == ThemeMode.dark));
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<ThemeMode>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: ThemeMode.light, label: Text('Açık'), icon: Icon(Icons.light_mode_outlined)),
          ButtonSegment(value: ThemeMode.dark, label: Text('Koyu'), icon: Icon(Icons.dark_mode_outlined)),
        ],
        selected: {dark ? ThemeMode.dark : ThemeMode.light},
        onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
      ),
    );
  }
}

// ---------------- Ad ----------------

class _NameSheet extends ConsumerStatefulWidget {
  const _NameSheet({required this.initial});
  final String initial;

  @override
  ConsumerState<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends ConsumerState<_NameSheet> {
  late final TextEditingController _name = TextEditingController(text: widget.initial);
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final local = Validators.fullName(_name.text);
    if (local != null) {
      setState(() => _error = local);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).updateName(_name.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop();
      AppSnack.show('Adın güncellendi.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.field('name') ?? e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          key: const Key('name-field'),
          label: 'Ad soyad',
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          errorText: _error,
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 16),
        AppButton(label: 'Kaydet', loading: _loading, onPressed: _save),
      ],
    );
  }
}

// ---------------- Şifre ----------------

class _PasswordSheet extends ConsumerStatefulWidget {
  const _PasswordSheet();

  @override
  ConsumerState<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends ConsumerState<_PasswordSheet> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _again = TextEditingController();
  String? _currentError;
  String? _nextError;
  String? _againError;
  bool _loading = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Kayıt ekranıyla aynı şifre kuralı (Validators).
    final currentError = Validators.required(_current.text, 'Mevcut şifreni yaz.');
    final nextError = Validators.newPassword(_next.text);
    final againError = Validators.confirmPassword(() => _next.text)(_again.text);
    setState(() {
      _currentError = currentError;
      _nextError = nextError;
      _againError = againError;
    });
    if (currentError != null || nextError != null || againError != null) return;

    setState(() => _loading = true);
    try {
      final message = await ref
          .read(authControllerProvider.notifier)
          .changePassword(currentPassword: _current.text, password: _next.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      AppSnack.show(message);
    } on ApiException catch (e) {
      if (!mounted) return;
      final current = e.field('current_password');
      final next = e.field('password');
      setState(() {
        _currentError = current;
        _nextError = next;
      });
      if (current == null && next == null) AppSnack.show(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          key: const Key('current-password-field'),
          label: 'Mevcut şifre',
          controller: _current,
          obscure: true,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.password],
          errorText: _currentError,
        ),
        const SizedBox(height: 12),
        AppTextField(
          key: const Key('new-password-field'),
          label: 'Yeni şifre',
          controller: _next,
          obscure: true,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          errorText: _nextError,
        ),
        const SizedBox(height: 12),
        AppTextField(
          key: const Key('new-password-again-field'),
          label: 'Yeni şifre tekrar',
          controller: _again,
          obscure: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          errorText: _againError,
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 16),
        AppButton(label: 'Şifreyi güncelle', loading: _loading, onPressed: _save),
      ],
    );
  }
}

// ---------------- Hesabı sil ----------------

class _DeleteAccountSheet extends ConsumerStatefulWidget {
  const _DeleteAccountSheet();

  @override
  ConsumerState<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<_DeleteAccountSheet> {
  final _password = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final local = Validators.loginPassword(_password.text);
    if (local != null) {
      setState(() => _error = local);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    try {
      await ref.read(authControllerProvider.notifier).deleteAccount(_password.text);
      // Oturum temizlendi: router girişe götürür; sheet'i kapat.
      if (navigator.mounted) navigator.pop();
      AppSnack.show('Hesabın silindi.');
    } on ApiException catch (e) {
      if (!mounted) return;
      final field = e.field('password');
      if (field != null) {
        setState(() => _error = field);
      } else {
        // 409 (ör. esnaf hesabı) ve diğer hatalar: sunucu mesajı.
        AppSnack.show(e.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const NoteBox(
          variant: NoteVariant.error,
          text: 'Hesabın ve kişisel verilerin kalıcı olarak silinir. Bu işlem geri alınamaz.',
        ),
        const SizedBox(height: 14),
        AppTextField(
          key: const Key('delete-password-field'),
          label: 'Şifre',
          hint: 'Onaylamak için şifreni yaz',
          controller: _password,
          obscure: true,
          textInputAction: TextInputAction.done,
          errorText: _error,
          onSubmitted: (_) => _delete(),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: 'Hesabımı kalıcı olarak sil',
          variant: AppButtonVariant.danger,
          loading: _loading,
          onPressed: _delete,
        ),
      ],
    );
  }
}
