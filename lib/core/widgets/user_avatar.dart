import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Kullanıcı profil fotoğrafı dairesi; fotoğraf yoksa (ya da yüklenemezse) adın baş harfleri.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.url, this.size = 52});
  final String name;
  final String? url;
  final double size;

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    final second = parts.length > 1 ? parts[1].characters.first : '';
    return '$first$second'.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final src = url;
    final fallback = Center(
      child: Text(
        initialsOf(name),
        style: TextStyle(fontSize: size * .35, fontWeight: FontWeight.w800, color: AppColors.onAccent),
      ),
    );
    final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context)).round();
    final Widget child;
    if (src == null || src.isEmpty) {
      child = fallback;
    } else if (src.startsWith('file://')) {
      // Mock mod: yeni seçilen yerel dosya.
      child = Image.file(
        File.fromUri(Uri.parse(src)),
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        errorBuilder: (_, _, _) => fallback,
      );
    } else {
      child = CachedNetworkImage(
        imageUrl: src,
        fit: BoxFit.cover,
        memCacheWidth: cacheWidth,
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
