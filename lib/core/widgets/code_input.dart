import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'app_button.dart';
import 'app_snackbar.dart';

/// Kutulu kod girişi (.otp). 6 hane (e-posta/sıfırlama kodu) ya da 4 hane (teslim kodu, `big: true`).
///
/// Kutuların üstünde saydam tek bir TextField durur: sayısal klavye, uzun basınca sistem "Yapıştır" menüsü,
/// SMS/e-posta kodu otomatik doldurma; yapıştırılan metinden kod ayıklanır ("123 456", "Kod: 123456").
/// Altında "Panodan yapıştır" butonu; son hanede [onCompleted] çağrılır.
class CodeInput extends StatefulWidget {
  const CodeInput({
    super.key,
    this.length = 6,
    this.controller,
    this.onChanged,
    this.onCompleted,
    this.hasError = false,
    this.enabled = true,
    this.autofocus = true,
    this.big,
    this.pasteButton = true,
  });

  /// 6 kutulu e-posta kodu.
  const CodeInput.six({
    super.key,
    this.controller,
    this.onChanged,
    this.onCompleted,
    this.hasError = false,
    this.enabled = true,
    this.autofocus = true,
    this.pasteButton = true,
  }) : length = 6,
       big = false;

  /// 4 kutulu büyük teslim kodu (E5).
  const CodeInput.four({
    super.key,
    this.controller,
    this.onChanged,
    this.onCompleted,
    this.hasError = false,
    this.enabled = true,
    this.autofocus = true,
    this.pasteButton = true,
  }) : length = 4,
       big = true;

  final int length;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final bool hasError;
  final bool enabled;
  final bool autofocus;

  /// `null` → 4 hanede büyük, 6 hanede normal.
  final bool? big;

  /// Kutuların altında "Panodan yapıştır" butonu.
  final bool pasteButton;

  /// Metinden [length] haneli kodu ayıklar: önce tek parça [length] haneli sayı ("Kod: 123456, 10 dk"),
  /// yoksa bütün rakamlar tam [length] hane ise onlar ("123 456", "12-34"). Bulamazsa `null`.
  static String? extractCode(String? text, int length) {
    if (text == null || text.isEmpty) return null;
    final run = RegExp('(?<!\\d)\\d{$length}(?!\\d)').firstMatch(text);
    if (run != null) return run.group(0);
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return digits.length == length ? digits : null;
  }

  @override
  State<CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<CodeInput> with WidgetsBindingObserver {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();
  final _focus = FocusNode();

  /// Panoda metin var mı (içerik okunmaz: Android 12+ her okumada "panoya erişti" bildirimi gösterir).
  bool _clipboardHasText = false;

  bool get _big => widget.big ?? widget.length <= 4;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onText);
    _focus.addListener(_onFocus);
    if (widget.pasteButton) {
      WidgetsBinding.instance.addObserver(this);
      _checkClipboard();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onText);
    if (widget.controller == null) _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // E-posta uygulamasından kodu kopyalayıp dönünce.
    if (state == AppLifecycleState.resumed) _checkClipboard();
  }

  void _onFocus() {
    setState(() {});
    if (_focus.hasFocus && widget.pasteButton) _checkClipboard();
  }

  Future<void> _checkClipboard() async {
    bool has;
    try {
      has = await Clipboard.hasStrings();
    } catch (_) {
      has = false;
    }
    if (mounted && has != _clipboardHasText) setState(() => _clipboardHasText = has);
  }

  Future<void> _pasteFromClipboard() async {
    ClipboardData? data;
    try {
      data = await Clipboard.getData(Clipboard.kTextPlain);
    } catch (_) {
      data = null;
    }
    if (!mounted) return;
    final code = CodeInput.extractCode(data?.text, widget.length);
    if (code == null) {
      AppSnack.show('Panoda ${widget.length} haneli kod bulunamadı.');
      return;
    }
    _controller.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
  }

  String _last = '';
  void _onText() {
    final text = _controller.text;
    // Kutular sırayla dolar: imleç hep sonda (dokunulan yerde değil), silme sondan başlar.
    // Aralık seçimi (uzun basınca "Yapıştır" menüsü) serbest.
    final sel = _controller.selection;
    if (sel.isValid && sel.isCollapsed && sel.baseOffset != text.length) {
      _controller.selection = TextSelection.collapsed(offset: text.length);
    }
    if (text == _last) return;
    _last = text;
    setState(() {});
    widget.onChanged?.call(text);
    if (text.length == widget.length) widget.onCompleted?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final text = _controller.text;
    final boxW = _big ? 58.0 : 44.0;
    final boxH = _big ? 68.0 : 56.0;
    final radius = _big ? 14.0 : 12.0;
    final fontSize = _big ? 30.0 : 24.0;
    const gap = 8.0;

    // Dar ekranda kutuları sığdır. LayoutBuilder KULLANMA: AuthPage IntrinsicHeight ister.
    final available = MediaQuery.sizeOf(context).width - AppSpacing.page * 2;
    final maxW = (available - gap * (widget.length - 1)) / widget.length;
    final w = maxW < boxW ? maxW : boxW;
    final h = boxH * (w / boxW);

    final boxes = Stack(
      alignment: Alignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.length; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              _Box(
                width: w,
                height: h,
                radius: radius,
                fontSize: fontSize * (w / boxW),
                char: i < text.length ? text[i] : null,
                focused:
                    widget.enabled &&
                    _focus.hasFocus &&
                    i == text.length.clamp(0, widget.length - 1) &&
                    text.length < widget.length,
                error: widget.hasError,
                enabled: widget.enabled,
              ),
            ],
          ],
        ),
        // Saydam giriş alanı: dokunma, klavye, uzun basınca yapıştır menüsü. Opacity(0) KULLANMA: çizilmeyen
        // alanın seçim araç çubuğu bağlantısı (CompositedTransformTarget) kurulmaz ve "Yapıştır" menüsü çıkmaz.
        Positioned.fill(
          child: TextSelectionTheme(
            data: const TextSelectionThemeData(
              cursorColor: Colors.transparent,
              selectionColor: Colors.transparent,
              selectionHandleColor: Colors.transparent,
            ),
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              autofocus: widget.autofocus,
              readOnly: !widget.enabled, // enabled:false odağı düşürür; klavye açık kalsın
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              showCursor: false,
              textAlign: TextAlign.center,
              textAlignVertical: TextAlignVertical.center,
              magnifierConfiguration: TextMagnifierConfiguration.disabled,
              inputFormatters: [_CodeFormatter(widget.length)],
              decoration: const InputDecoration(
                isCollapsed: true,
                counterText: '',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
              ),
              style: const TextStyle(color: Colors.transparent, height: 1),
            ),
          ),
        ),
      ],
    );

    if (!widget.pasteButton) return boxes;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        boxes,
        const SizedBox(height: 4),
        AppButton.text(
          label: 'Panodan yapıştır',
          icon: Icons.content_paste_rounded,
          size: AppButtonSize.small,
          expand: false,
          onPressed: widget.enabled && _clipboardHasText ? _pasteFromClipboard : null,
        ),
      ],
    );
  }
}

/// Yalnız rakam, en çok [length] hane. Yapıştırılan parçada kod varsa ("Kod: 123456") alanın yerine o yazılır;
/// tek tek yazma ve silme olağan çalışır.
class _CodeFormatter extends TextInputFormatter {
  _CodeFormatter(this.length);

  final int length;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final inserted = _insertedText(oldValue.text, newValue.text);
    if (inserted.length > 1) {
      final code = CodeInput.extractCode(inserted, length);
      if (code != null) return _value(code);
    }
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits == newValue.text && digits.length <= length) return newValue;
    return _value(digits.length > length ? digits.substring(0, length) : digits);
  }

  static TextEditingValue _value(String text) =>
      TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));

  /// Eski ve yeni metnin ortak baş/son kısmı çıkınca kalan, eklenen parça.
  static String _insertedText(String before, String after) {
    var start = 0;
    while (start < before.length && start < after.length && before[start] == after[start]) {
      start++;
    }
    var end = 0;
    while (end < before.length - start &&
        end < after.length - start &&
        before[before.length - 1 - end] == after[after.length - 1 - end]) {
      end++;
    }
    return after.substring(start, after.length - end);
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.width,
    required this.height,
    required this.radius,
    required this.fontSize,
    required this.char,
    required this.focused,
    required this.error,
    required this.enabled,
  });

  final double width;
  final double height;
  final double radius;
  final double fontSize;
  final String? char;
  final bool focused;
  final bool error;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final borderColor = error ? AppColors.err : (focused ? AppColors.heading : AppColors.line2);
    final borderWidth = (error || focused) ? 2.0 : 1.5;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: enabled ? AppColors.surface : AppColors.muteSoft,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      alignment: Alignment.center,
      child: char != null
          ? Text(
              char!,
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w800,
                fontSize: fontSize,
                color: error ? AppColors.err : AppColors.heading,
              ),
            )
          : (focused ? Container(width: 2, height: fontSize, color: AppColors.heading) : null),
    );
  }
}
