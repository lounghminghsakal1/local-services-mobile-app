import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/shell_back.dart';
import '../../../bookings/presentation/providers/booking_providers.dart';

/// Customer bottom navigation: Home · Bookings · Account.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needsAction = ref.watch(bookingsProvider).value?.where((b) => b.status.needsCustomerAction).length ?? 0;
    return ShellBackHandler(
      shell: shell,
      child: Scaffold(
        body: shell,
        bottomNavigationBar: AppNavBar(
          index: shell.currentIndex,
          onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          items: [
            const NavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
            NavItem(Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Bookings', badge: needsAction),
            const NavItem(Icons.person_outline_rounded, Icons.person_rounded, 'Account'),
          ],
        ),
      ),
    );
  }
}
