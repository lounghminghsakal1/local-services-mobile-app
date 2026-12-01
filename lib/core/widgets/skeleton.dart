import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Light sweep that moves across its child (grey placeholder shapes) while data loads.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) {
          final dx = rect.width * (_c.value * 2.5 - 1.25);
          return LinearGradient(
            colors: const [AppColors.fog, Color(0xFFFBFAFE), AppColors.fog],
            stops: const [0.35, 0.5, 0.65],
          ).createShader(Rect.fromLTWH(dx, 0, rect.width, rect.height));
        },
        child: child,
      ),
    );
  }
}

/// A rounded grey block used inside skeletons.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius = 8});
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(color: AppColors.fog, borderRadius: BorderRadius.circular(radius)),
  );
}

/// Placeholder cards shaped like the app's list rows (icon tile, two text lines, pill).
class SkeletonCards extends StatelessWidget {
  const SkeletonCards({super.key, this.count = 4, this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 16)});
  final int count;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView.separated(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              const SkeletonBox(width: 48, height: 48, radius: 14),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: i.isEven ? 120 : 150, height: 14),
                    const SizedBox(height: 10),
                    SkeletonBox(width: i.isEven ? 180 : 140, height: 12),
                  ],
                ),
              ),
              const SkeletonBox(width: 64, height: 24, radius: 12),
            ],
          ),
        ),
      ),
    );
  }
}
