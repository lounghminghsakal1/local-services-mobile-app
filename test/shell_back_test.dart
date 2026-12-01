import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:local_services_customer_app/core/widgets/shell_back.dart';

/// Android Back on the tab shells: other tab -> Home, Home -> "press again", twice -> exit.
void main() {
  late GoRouter router;
  late List<MethodCall> platformCalls;

  Future<void> pumpShell(WidgetTester tester) async {
    platformCalls = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
    router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => ShellBackHandler(shell: shell, child: Scaffold(body: shell)),
          branches: [
            StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const Text('HOME'))]),
            StatefulShellBranch(routes: [GoRoute(path: '/bookings', builder: (_, _) => const Text('BOOKINGS'))]),
          ],
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  bool exited() => platformCalls.any((c) => c.method == 'SystemNavigator.pop');

  testWidgets('Back on another tab goes to Home instead of closing the app', (tester) async {
    await pumpShell(tester);
    router.go('/bookings');
    await tester.pumpAndSettle();
    expect(find.text('BOOKINGS'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
    expect(exited(), isFalse);
  });

  testWidgets('Back on Home asks once, then exits on the second press', (tester) async {
    await pumpShell(tester);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Press back again to exit'), findsOneWidget);
    expect(exited(), isFalse);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(exited(), isTrue);
  });
}
