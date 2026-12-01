import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// Android back button for the tab shells (customer and partner).
///
/// Switching tabs doesn't push a page, so without this, Back on any tab closed the app.
/// Now: Back on another tab returns to the first tab (Home); on Home, a first Back shows
/// "Press back again to exit" and a second one within 2 seconds leaves the app.
class ShellBackHandler extends StatefulWidget {
  const ShellBackHandler({super.key, required this.shell, required this.child});
  final StatefulNavigationShell shell;
  final Widget child;

  @override
  State<ShellBackHandler> createState() => _ShellBackHandlerState();
}

class _ShellBackHandlerState extends State<ShellBackHandler> {
  static const _exitWindow = Duration(seconds: 2);
  DateTime? _lastBack;

  void _onBack(bool didPop, Object? _) {
    if (didPop) return;
    if (widget.shell.currentIndex != 0) {
      widget.shell.goBranch(0);
      return;
    }
    final now = DateTime.now();
    if (_lastBack != null && now.difference(_lastBack!) < _exitWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Press back again to exit'), duration: _exitWindow));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(canPop: false, onPopInvokedWithResult: _onBack, child: widget.child);
  }
}
