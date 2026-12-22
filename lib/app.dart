import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_screen.dart';
import 'services/session_service.dart';

class LusaApp extends StatefulWidget {
  const LusaApp({super.key});

  @override
  State<LusaApp> createState() => _LusaAppState();
}

class _LusaAppState extends State<LusaApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final SessionService _session;
  bool _wasLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _session = context.read<SessionService>();
    _wasLoggedIn = _session.isLoggedIn;
    _session.addListener(_onSessionChanged);
  }

  /// Si la sesion expira estando en una pantalla interna, se regresa al inicio de sesion.
  void _onSessionChanged() {
    if (_wasLoggedIn && !_session.isLoggedIn) {
      _navigator.currentState?.popUntil((route) => route.isFirst);
    }
    _wasLoggedIn = _session.isLoggedIn;
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigator,
      theme: AppTheme.light(),
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Consumer<SessionService>(
        builder: (context, session, _) => session.isLoggedIn ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }
}
