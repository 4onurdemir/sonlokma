import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import 'update_service.dart';

/// Açılışta ve uygulama öne geldiğinde güncelleme kontrolü yapar (sıklığı [UpdateService] sınırlar) ve yeni sürüm
/// varsa [UpdateDialog]'u uygulamanın ÜSTÜNE çizer.
///
/// `MaterialApp.builder` içinde durur, Navigator'a rota eklemez: açılıştaki yönlendirmeler (O1 → giriş/keşfet)
/// diyaloğu kapatamaz, zorunlu güncellemede alttaki ekrana dokunulamaz.
class UpdateGate extends ConsumerStatefulWidget {
  const UpdateGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends ConsumerState<UpdateGate> with WidgetsBindingObserver {
  UpdateInfo? _update;
  bool _mandatory = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_check()); // açılışı bekletmez
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_check());
  }

  /// Geri tuşu: diyalog açıkken alttaki sayfaya gitmez. İsteğe bağlıysa diyaloğu kapatır, zorunluysa yutulur.
  @override
  Future<bool> didPopRoute() async {
    if (_update == null) return false;
    if (!_mandatory) _close();
    return true;
  }

  Future<void> _check() async {
    if (_update != null) return;
    final service = ref.read(updateServiceProvider);
    final update = await service.check();
    if (!mounted || update == null || _update != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _update = update;
      _mandatory = update.isMandatoryFor(service.currentBuild);
    });
  }

  void _close() => setState(() => _update = null);

  @override
  Widget build(BuildContext context) {
    final update = _update;
    if (update == null) return widget.child;
    return Stack(
      children: [
        widget.child,
        const ModalBarrier(dismissible: false, color: Colors.black54),
        UpdateDialog(update: update, mandatory: _mandatory, onLater: _close),
      ],
    );
  }
}

enum _Stage { idle, downloading, downloaded, failed }

/// "Yeni sürüm var": APK'yı ilerleme çubuğuyla indirir, sonra Android paket yükleyicisini açar.
/// [mandatory] ise "Sonra" yoktur.
class UpdateDialog extends ConsumerStatefulWidget {
  const UpdateDialog({super.key, required this.update, required this.mandatory, required this.onLater});

  final UpdateInfo update;
  final bool mandatory;

  /// "Sonra": diyaloğu kaldırır (State dispose olur, süren indirme iptal edilir).
  final VoidCallback onLater;

  @override
  ConsumerState<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<UpdateDialog> {
  final _progress = ValueNotifier<double?>(null);
  CancelToken? _cancelToken;
  File? _apk;
  _Stage _stage = _Stage.idle;
  String _error = '';

  @override
  void dispose() {
    _cancelToken?.cancel();
    _progress.dispose();
    super.dispose();
  }

  /// İndirilmiş dosya varsa yeniden indirmeden yükleyiciyi açar (izin ekranından dönünce de bu yol).
  Future<void> _update() async {
    final service = ref.read(updateServiceProvider);
    try {
      var apk = _apk;
      if (apk == null) {
        final token = _cancelToken = CancelToken();
        _progress.value = null;
        setState(() => _stage = _Stage.downloading);
        apk = await service.download(
          widget.update,
          cancelToken: token,
          onProgress: (value) {
            if (!token.isCancelled) _progress.value = value;
          },
        );
        if (!mounted) return;
        _apk = apk;
      }
      final opened = await service.install(apk);
      if (!mounted) return;
      if (opened) {
        setState(() => _stage = _Stage.downloaded);
      } else {
        _apk = null;
        _fail('Kurulum başlatılamadı. Tekrar dene.');
      }
    } catch (_) {
      _apk = null;
      if (mounted) _fail('Güncelleme indirilemedi. İnternet bağlantını kontrol edip tekrar dene.');
    }
  }

  void _fail(String message) => setState(() {
    _stage = _Stage.failed;
    _error = message;
  });

  @override
  Widget build(BuildContext context) {
    final update = widget.update;
    final downloading = _stage == _Stage.downloading;
    return AlertDialog(
      title: const Text('Yeni sürüm var', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (update.versionName.isNotEmpty)
            Text('Sürüm ${update.versionName}', style: AppTextStyles.label, textAlign: TextAlign.center),
          if (update.notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: SingleChildScrollView(child: Text(update.notes, textAlign: TextAlign.center)),
            ),
          ],
          if (widget.mandatory && _stage == _Stage.idle) ...[
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Devam etmek için bu güncellemeyi kurman gerekiyor.',
              style: AppTextStyles.small,
              textAlign: TextAlign.center,
            ),
          ],
          if (downloading) ...[const SizedBox(height: AppSpacing.lg), _DownloadProgress(progress: _progress)],
          if (downloading || _stage == _Stage.downloaded) ...[
            const SizedBox(height: AppSpacing.md),
            // Bazı cihazlarda (Android 16 emülatörü) izin ekranından dönünce yükleyici kendiliğinden açılmıyor.
            const NoteBox(
              text:
                  'Android izin isterse “Bu kaynaktan izin ver”i açıp geri dön. Kurulum başlamazsa yeniden “Güncelle”ye dokun.',
            ),
          ],
          if (_stage == _Stage.failed) ...[
            const SizedBox(height: AppSpacing.md),
            NoteBox(text: _error, variant: NoteVariant.error),
          ],
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        if (!widget.mandatory)
          TextButton(
            onPressed: widget.onLater,
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Sonra'),
          ),
        if (!downloading)
          TextButton(
            onPressed: _update,
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: Text(_stage == _Stage.failed ? 'Tekrar dene' : 'Güncelle'),
          ),
      ],
    );
  }
}

/// Yalnız ilerleme değişince yeniden çizilir (diyaloğun tamamı değil).
class _DownloadProgress extends StatelessWidget {
  const _DownloadProgress({required this.progress});
  final ValueNotifier<double?> progress;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double?>(
      valueListenable: progress,
      builder: (context, value, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: AppRadius.all(AppRadius.pill),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 6,
              color: AppColors.secondary,
              backgroundColor: AppColors.accentSoft,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(value == null ? 'İndiriliyor…' : 'İndiriliyor… %${(value * 100).floor()}', style: AppTextStyles.small),
        ],
      ),
    );
  }
}
