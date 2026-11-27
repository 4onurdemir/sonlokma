import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Alt sheet kabı (.sheet): tutamak + başlık satırı (+ kapat) + içerik + (isteğe bağlı) sabit alt buton.
///
/// ```dart
/// final ok = await showAppSheet<bool>(context, title: 'Filtrele', child: ..., footer: AppButton(...));
/// ```
Future<T?> showAppSheet<T>(
  BuildContext context, {
  String? title,
  required Widget child,
  Widget? footer,
  Widget? headerAction,
  bool showClose = true,
  bool scrollable = true,
  bool isDismissible = true,
  bool useRootNavigator = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: isDismissible,
    useRootNavigator: useRootNavigator,
    builder: (context) => AppSheet(
      title: title,
      footer: footer,
      headerAction: headerAction,
      showClose: showClose,
      scrollable: scrollable,
      child: child,
    ),
  );
}

class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    this.title,
    required this.child,
    this.footer,
    this.headerAction,
    this.showClose = true,
    this.scrollable = true,
  });

  final String? title;
  final Widget child;
  final Widget? footer;
  final Widget? headerAction;
  final bool showClose;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 14),
              decoration: BoxDecoration(color: AppColors.sheetHandle, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          if (title != null || showClose)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
              child: Row(
                children: [
                  Expanded(child: Text(title ?? '', style: AppTextStyles.h3.copyWith(fontSize: 19))),
                  ?headerAction,
                  if (showClose)
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Kapat',
                    ),
                ],
              ),
            ),
          Flexible(
            child: scrollable
                ? SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: child)
                : Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: child),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, footer == null ? 0 : 12, 20, 16 + safeBottom),
            child: footer ?? const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
