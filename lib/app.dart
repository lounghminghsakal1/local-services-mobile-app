import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/env.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class CustomerApp extends ConsumerWidget {
  const CustomerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: Env.appName,
      debugShowCheckedModeBanner: false,
      // The HomeServe design is a single light theme (Iris / Coral / Mint on Mist).
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      scrollBehavior: const _SoftScroll(),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}

/// Gentle bounce at the ends of every list, no glow, and mouse drag on web/desktop.
class _SoftScroll extends MaterialScrollBehavior {
  const _SoftScroll();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;

  @override
  Set<PointerDeviceKind> get dragDevices => {...super.dragDevices, PointerDeviceKind.mouse};
}
