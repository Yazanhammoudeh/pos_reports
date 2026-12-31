import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'data/dto/user_dto.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/screens/config/server_config_screen.dart';
import 'presentation/screens/dashboard/dashboard_screen.dart';
import 'presentation/screens/login/login_screen.dart';
import 'presentation/widgets/exit_confirm.dart';

class GctReportsApp extends StatelessWidget {
  const GctReportsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GCT POS Reports',
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      darkTheme: buildAppTheme(brightness: Brightness.dark),
      // Arabic UI must flow right-to-left for every Row/Wrap/button, not just
      // the text inside it.
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const ExitGuard(child: _AppGate()),
    );
  }
}

enum _Route { loading, configure, login, dashboard }

class _AppGate extends ConsumerStatefulWidget {
  const _AppGate();

  @override
  ConsumerState<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<_AppGate> {
  _Route _route = _Route.loading;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decide());
  }

  Future<void> _decide() async {
    final repo = await ref.read(configRepositoryProvider.future);
    final saved = repo.readServerConfig();
    if (saved != null) {
      ref.read(apiClientProvider).updateConfig(saved);
      ref.read(serverConfigProvider.notifier).state = saved;
    }
    await ref.read(tokenReadyProvider.future);
    if (!mounted) return;
    // Start directly on PIN login; the server address is loaded from storage
    // (or the default suggestion) and can be changed via the settings gear.
    setState(() => _route = _Route.login);
  }

  void _onLoggedIn(PosUser user) {
    if (!mounted) return;
    setState(() => _route = _Route.dashboard);
  }

  @override
  Widget build(BuildContext context) {
    return switch (_route) {
      _Route.loading =>
        const Scaffold(body: Center(child: CircularProgressIndicator())),
      _Route.configure => ServerConfigScreen(
          onSaved: () => setState(() => _route = _Route.login),
        ),
      _Route.login => LoginScreen(
          onLoggedIn: _onLoggedIn,
          onConfigure: () => setState(() => _route = _Route.configure),
        ),
      _Route.dashboard => DashboardScreen(
          onSignOut: () {
            ref.read(sessionProvider).signOut();
            setState(() => _route = _Route.login);
          },
        ),
    };
  }
}

