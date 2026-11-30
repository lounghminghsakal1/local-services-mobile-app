import 'package:flutter/material.dart';

import '../../../../core/config/env.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/brand_mark.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget ring(double d, {double border = 0.10, bool fill = false}) => Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill ? Colors.white.withValues(alpha: 0.06) : null,
        border: fill ? null : Border.all(color: Colors.white.withValues(alpha: border)),
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.iris,
      body: Stack(
        alignment: Alignment.center,
        children: [
          ring(560),
          ring(400, border: 0.14),
          ring(250, fill: true),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(size: 96, inverted: true),
              const SizedBox(height: 24),
              Text(
                Env.appName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Trusted help, right at your door',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Positioned(
            bottom: 64,
            child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white.withValues(alpha: 0.8)),
            ),
          ),
        ],
      ),
    );
  }
}
