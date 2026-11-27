import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Parlayan iskelet kutusu (.sk).
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 12, this.radius = 8});
  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * 3 - 1; // -1 → 2
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(t - 1, 0),
              end: Alignment(t + 1, 0),
              colors: const [AppColors.skeleton, AppColors.skeletonHi, AppColors.skeleton],
            ),
          ),
        );
      },
    );
  }
}

/// İlan kartı iskeleti (M2 ızgarası, 2 sütun).
class SkeletonListingCard extends StatelessWidget {
  const SkeletonListingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      clipBehavior: Clip.antiAlias,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(height: 118, radius: 0),
          Padding(
            padding: EdgeInsets.fromLTRB(10, 9, 10, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(),
                SizedBox(height: 6),
                FractionallySizedBox(widthFactor: .7, child: Skeleton()),
                SizedBox(height: 6),
                FractionallySizedBox(widthFactor: .5, child: Skeleton(height: 18)),
                SizedBox(height: 6),
                FractionallySizedBox(widthFactor: .85, child: Skeleton(height: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 6 iskelet kartlı ızgara (liste yüklenirken).
class SkeletonListingGrid extends StatelessWidget {
  const SkeletonListingGrid({super.key, this.count = 6});
  final int count;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.page),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: 236,
      ),
      itemCount: count,
      itemBuilder: (_, _) => const SkeletonListingCard(),
    );
  }
}

/// Satır iskeleti (sipariş listesi vb.).
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 5, this.itemHeight = 76});
  final int count;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.page),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, _) => Skeleton(height: itemHeight, radius: AppRadius.card),
    );
  }
}
