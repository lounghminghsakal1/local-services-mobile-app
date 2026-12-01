import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// The HomeServe logo (assets/brand/logo.svg rendered to PNG): a white house with a coral
/// sun on an Iris tile. Same artwork as the launcher icon, splash and admin favicon.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56, this.inverted = false, this.shadow = true});
  final double size;

  /// Adds a white ring so the tile stands out on Iris backgrounds.
  final bool inverted;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.227),
        border: inverted ? Border.all(color: Colors.white.withValues(alpha: 0.9), width: size * 0.03) : null,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: AppColors.iris.withValues(alpha: 0.30),
                  blurRadius: size * 0.3,
                  offset: Offset(0, size * 0.1),
                ),
              ]
            : null,
      ),
      child: Image.asset('assets/brand/logo_512.png', width: size, height: size, filterQuality: FilterQuality.medium),
    );
  }
}

/// Small logo + "HomeServe".
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.color = AppColors.ink});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandMark(size: 30, shadow: false),
        const SizedBox(width: 10),
        Text(
          'HomeServe',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: color),
        ),
      ],
    );
  }
}
