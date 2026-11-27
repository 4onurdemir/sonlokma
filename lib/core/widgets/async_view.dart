import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'error_state.dart';
import 'gun_sonu_logo.dart';

/// `AsyncValue` için standart yükleniyor / hata / veri görünümü.
///
/// ```dart
/// AsyncView(value: ref.watch(myOrdersProvider), onRetry: () => ref.invalidate(myOrdersProvider),
///   loading: const SkeletonList(), data: (orders) => ...)
/// ```
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.data, this.loading, this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget? loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: true,
      data: data,
      loading: () => loading ?? const Center(child: GunSonuLoader()),
      error: (e, _) => ErrorState(error: e, onRetry: onRetry),
    );
  }
}
