import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

/// Global navigator key so the confirm dialog can be shown from places
/// without a BuildContext (e.g. the desktop window-close listener).
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Asks the user to confirm closing the app.
/// Returns true only when the user taps "نعم".
Future<bool> showExitConfirmDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: const Text('إغلاق التطبيق'),
        content: const Text('هل أنت متأكد أنك تريد إغلاق التطبيق؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('لا'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('نعم'),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

/// Closes the app on the current platform.
Future<void> closeApp() async {
  if (kIsWeb) return;
  if (Platform.isAndroid || Platform.isIOS) {
    await SystemNavigator.pop();
  } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.destroy();
  }
}

/// Handles the desktop window close button (X) when
/// [windowManager.setPreventClose] is enabled.
class AppCloseListener with WindowListener {
  bool _confirming = false;

  @override
  void onWindowClose() async {
    if (_confirming) return;
    final context = appNavigatorKey.currentContext;
    if (context == null) {
      await windowManager.destroy();
      return;
    }
    _confirming = true;
    final confirmed = await showExitConfirmDialog(context);
    _confirming = false;
    if (confirmed) {
      await windowManager.destroy();
    }
  }
}

/// Intercepts the Android system back button on the root route and asks for
/// confirmation before closing the app. Pushed routes (attendance, PDF viewer,
/// ...) still pop normally because this guard wraps only the root route.
class ExitGuard extends StatefulWidget {
  const ExitGuard({super.key, required this.child});

  final Widget child;

  @override
  State<ExitGuard> createState() => _ExitGuardState();
}

class _ExitGuardState extends State<ExitGuard> {
  bool _confirming = false;

  Future<void> _onBackPressed() async {
    if (_confirming) return;
    final context = appNavigatorKey.currentContext;
    if (context == null) return;
    _confirming = true;
    final confirmed = await showExitConfirmDialog(context);
    _confirming = false;
    if (confirmed) {
      await closeApp();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onBackPressed();
      },
      child: widget.child,
    );
  }
}
