import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/shell_back.dart';
import '../providers/partner_providers.dart';

/// Partner bottom navigation (Ink accent = "partner mode"). Also keeps the
/// partner's location fresh: on open, on resume and every few minutes while
/// online (the backend ignores locations older than 3 hours).
class PartnerShell extends ConsumerStatefulWidget {
  const PartnerShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<PartnerShell> createState() => _PartnerShellState();
}

class _PartnerShellState extends ConsumerState<PartnerShell> with WidgetsBindingObserver {
  static const _syncEvery = Duration(minutes: 5);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    _timer = Timer.periodic(_syncEvery, (_) => _sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sync();
      ref.read(partnerProfileProvider.notifier).refresh().ignore();
      ref.invalidate(pendingOffersProvider);
    }
  }

  /// Silent: the home screen shows a banner when the location is stale.
  Future<void> _sync() async {
    final profile = ref.read(partnerProfileProvider).value;
    if (profile != null && !profile.isOnline) return;
    try {
      await ref.read(partnerProfileProvider.notifier).syncDeviceLocation();
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final newOffers = ref.watch(pendingOffersProvider).value?.length ?? 0;
    final shell = widget.shell;
    return ShellBackHandler(
      shell: shell,
      child: Scaffold(
        body: shell,
        bottomNavigationBar: AppNavBar(
          activeColor: AppColors.ink,
          index: shell.currentIndex,
          onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          items: [
            const NavItem(Icons.dashboard_outlined, Icons.dashboard_rounded, 'Home'),
            NavItem(Icons.work_outline_rounded, Icons.work_rounded, 'Jobs', badge: newOffers),
            const NavItem(Icons.handyman_outlined, Icons.handyman_rounded, 'Services'),
            const NavItem(Icons.person_outline_rounded, Icons.person_rounded, 'Account'),
          ],
        ),
      ),
    );
  }
}
