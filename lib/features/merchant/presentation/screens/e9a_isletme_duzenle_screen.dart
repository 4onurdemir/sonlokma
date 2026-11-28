import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/api_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../providers/merchant_providers.dart';
import '../widgets/merchant_widgets.dart';

/// E9.a · İşletme bilgileri (onaylı işletme): tabela adı, logo, kapak görseli, açıklama.
/// Unvan, VKN, IBAN ve vergi levhası onaylı işletmede kilitli (409 `business_locked_fields`); burada yok, E9'da salt okunur.
class E9aIsletmeDuzenleScreen extends ConsumerWidget {
  const E9aIsletmeDuzenleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(ownBusinessProvider);
    // Form bir kez kurulur; kayıt sonrası tazelenen veri alanları ezmez.
    if (value.hasValue) return _Form(business: value.requireValue);
    return Scaffold(
      appBar: AppBar(title: const Text('İşletme bilgileri')),
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(ownBusinessProvider),
        data: (_) => const SizedBox.shrink(),
      ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.business});
  final OwnBusiness business;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  static const _maxDescription = 500;

  late final _initial = widget.business.business;
  late final _name = TextEditingController(text: _initial.displayName);
  late final _description = TextEditingController(text: _initial.description ?? '');
  String? _logoPath;
  String? _coverPath;
  bool _saving = false;
  Map<String, String> _errors = const {};

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final p = await pickPhoto(context, ref, title: 'Logo');
    if (p != null && mounted) setState(() => _logoPath = p);
  }

  Future<void> _pickCover() async {
    final p = await pickPhoto(context, ref, title: 'İşletme görseli');
    if (p != null && mounted) setState(() => _coverPath = p);
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    final description = _description.text.trim();
    if (name.length < 2 || name.length > 120) {
      setState(() => _errors = const {'display_name': 'Müşterilerin göreceği işletme adını yaz.'});
      return;
    }
    // Yalnız değişen alanlar gider.
    final update = BusinessInfoUpdate(
      displayName: name == _initial.displayName ? null : name,
      description: description == (_initial.description ?? '').trim() ? null : description,
      logoPath: _logoPath,
      coverPath: _coverPath,
    );
    if (update.isEmpty) {
      context.pop();
      return;
    }
    setState(() {
      _saving = true;
      _errors = const {};
    });
    try {
      await ref.read(merchantRepositoryProvider).updateBusinessInfo(update);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errors = e.fieldErrors;
      });
      AppSnack.show(e.message);
      return;
    }
    if (!mounted) return;
    ref.invalidate(ownBusinessProvider);
    refreshMerchantData(ref);
    final auth = ref.read(authControllerProvider.notifier);
    AppSnack.show('Kaydedildi');
    context.pop();
    // Oturumdaki işletme özeti (ad/logo) da tazelensin; başarısızsa kayıt yine geçerli, sonraki açılışta tazelenir.
    // Pop'tan SONRA: oturum değişimi router'ı yeniler; yenileme pop'tan önceki yığını yakalarsa bu ekranı geri getirir.
    unawaited(auth.refreshSession().catchError((Object _) {}));
  }

  @override
  Widget build(BuildContext context) {
    final logo = _logoPath ?? _initial.logoUrl;
    final cover = _coverPath ?? _initial.coverUrl;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close_rounded), tooltip: 'Kapat', onPressed: () => context.pop()),
        title: const Text('İşletme bilgileri'),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        // Alt çubuk klavyenin arkasında kalmasın: klavye yüksekliği kadar yukarı taşınır.
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          12 + MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: AppButton(label: 'Kaydet', loading: _saving, onPressed: _save),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 16, AppSpacing.page, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  GestureDetector(
                    key: const ValueKey('pick-logo'),
                    onTap: _pickLogo,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ListenableBuilder(
                          listenable: _name,
                          builder: (_, _) => BusinessLogo(name: _name.text, url: logo, size: 84),
                        ),
                        const Positioned(right: -2, bottom: -2, child: _EditDot()),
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
                            key: const ValueKey('pick-cover'),
                            label: 'İşletme görseli ekle',
                            icon: Icons.add_photo_alternate_outlined,
                            onTap: _pickCover,
                          )
                        : GestureDetector(
                            key: const ValueKey('pick-cover'),
                            onTap: _pickCover,
                            child: ListingThumb(photo: cover, height: 84, radius: 14),
                          ),
                    const SizedBox(height: 6),
                    Text(
                      cover == null ? 'Kapak (isteğe bağlı)' : 'Kapak · değiştirmek için dokun',
                      style: AppTextStyles.tiny.copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AppTextField(
            key: const ValueKey('display-name'),
            label: 'Tabela adı',
            controller: _name,
            hint: 'Ör. Lale Pastanesi',
            textCapitalization: TextCapitalization.words,
            errorText: _errors['display_name'],
            inputFormatters: [LengthLimitingTextInputFormatter(120)],
          ),
          const SizedBox(height: 6),
          const HintLine('Müşteriler seni bu adla görür; resmi unvan görünmez.', icon: Icons.visibility_outlined),
          const SizedBox(height: 16),
          FieldBlock(
            label: 'Açıklama',
            optional: true,
            child: AppTextField(
              key: const ValueKey('description'),
              controller: _description,
              hint: 'İşletmeni birkaç cümleyle tanıt: ne satıyorsun, neyinle bilinirsin?',
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              errorText: _errors['description'],
              inputFormatters: [LengthLimitingTextInputFormatter(_maxDescription)],
            ),
          ),
          const SizedBox(height: 6),
          ListenableBuilder(
            listenable: _description,
            builder: (_, _) => HintLine(
              'Müşteri profilinde görünür · ${_description.text.characters.length}/$_maxDescription',
              icon: Icons.visibility_outlined,
            ),
          ),
          if (_errors['logo'] != null || _errors['cover'] != null) ...[
            const SizedBox(height: 12),
            HintLine((_errors['logo'] ?? _errors['cover'])!, icon: Icons.error_rounded, error: true),
          ],
        ],
      ),
    );
  }
}

/// Logonun köşesindeki kalem rozeti.
class _EditDot extends StatelessWidget {
  const _EditDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.background, width: 2),
      ),
      child: Icon(Icons.edit_rounded, size: 15, color: AppColors.onPrimary),
    );
  }
}
