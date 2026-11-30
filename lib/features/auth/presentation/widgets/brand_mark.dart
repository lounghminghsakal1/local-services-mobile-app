import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// The HomeServe logo: a house in a rounded tile with a coral dot.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56, this.inverted = false});
  final double size;

  /// White tile with an Iris house (for Iris backgrounds).
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final bg = inverted ? Colors.white : AppColors.iris;
    final fg = inverted ? AppColors.iris : Colors.white;
    return SizedBox.square(
      dimension: size + size * 0.1,
      child: Stack(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.31)),
            child: Icon(Icons.home_outlined, color: fg, size: size * 0.56),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.32,
              height: size * 0.32,
              decoration: BoxDecoration(
                color: AppColors.coral,
                shape: BoxShape.circle,
                border: Border.all(color: inverted ? AppColors.iris : AppColors.mist, width: size * 0.045),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "HomeServe" wordmark next to a small logo.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.color = AppColors.iris});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      'HomeServe',
      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: color),
    );
  }
}
