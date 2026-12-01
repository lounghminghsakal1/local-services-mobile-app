import 'package:flutter/material.dart';

import '../../../../core/config/env.dart';
import '../../../../core/theme/app_theme.dart';
import '../widgets/brand_mark.dart';

/// Shown while the saved session is restored. Same Mist background and centred logo as the
/// native launch screen, so opening the app is one smooth hand-off instead of a colour flash.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mist,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(size: 96),
              const SizedBox(height: 26),
              Text(Env.appName, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
              const SizedBox(height: 6),
              const Text(
                'Trusted help, right at your door',
                style: TextStyle(color: AppColors.muted, fontSize: 15, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 40),
              const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
            ],
          ),
        ),
      ),
    );
  }
}
