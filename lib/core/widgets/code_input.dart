import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Kutulu kod girişi (.otp). 6 hane (e-posta/sıfırlama kodu) ya da 4 hane (teslim kodu, `big: true`).
///
/// Görünmez tek bir TextField üstüne çizilir: sayısal klavye, yapıştırma ("123 456" de olur),
/// SMS/e-posta kodu otomatik doldurma; son hanede [onCompleted] çağrılır.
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

  @override
  State<CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<CodeInput> {
  late final TextEditingController _controller = widget.controller ?? TextEditingController();
  final _focus = FocusNode();

  bool get _big => widget.big ?? widget.length <= 4;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onText);
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.removeListener(_onText);
    if (widget.controller == null) _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _last = '';
  void _onText() {
    final text = _controller.text;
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

    return Stack(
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
        // Görünmez giriş alanı: dokunma, klavye ve yapıştırmayı alır.
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              autofocus: widget.autofocus,
              readOnly: !widget.enabled, // enabled:false odağı düşürür; klavye açık kalsın
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              showCursor: false,
              maxLength: widget.length,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(widget.length),
              ],
              decoration: const InputDecoration(
                counterText: '',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
              style: const TextStyle(color: Colors.transparent),
            ),
          ),
        ),
      ],
    );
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
