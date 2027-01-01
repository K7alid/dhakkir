import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/app_controller.dart';
import 'onboarding/onboarding_screen.dart';
import 'reminder_view.dart';
import 'shell.dart';
import 'theme.dart';

class DhakkirApp extends StatefulWidget {
  const DhakkirApp({super.key});

  @override
  State<DhakkirApp> createState() => _DhakkirAppState();
}

class _DhakkirAppState extends State<DhakkirApp> {
  final _navigator = GlobalKey<NavigatorState>();
  final _light = buildTheme(Brightness.light);
  final _dark = buildTheme(Brightness.dark);
  late final AppController _c = AppScope.read(context);
  late final StreamSubscription<String> _opens;
  late final AppLifecycleListener _life;
  Route<void>? _opened;
  var _shown = true;

  @override
  void initState() {
    super.initState();
    _opens = _c.engine.onOpenReminder.listen(_open);
    _life = AppLifecycleListener(
      onResume: _c.engine.refresh,
      onShow: () => setState(() => _shown = true),
      onHide: () => setState(() => _shown = false),
    );
  }

  @override
  void dispose() {
    _opens.cancel();
    _life.dispose();
    super.dispose();
  }

  void _open(String id) {
    final r = _c.repo.reminder(id);
    final nav = _navigator.currentState;
    if (r == null || !mounted) return;
    if (nav == null) {
      // Launched from a reminder: wait for the first frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _open(id));
      return;
    }
    final route = MaterialPageRoute<void>(builder: (_) => ReminderView(r));
    final old = _opened;
    if (old != null && old.isActive) nav.removeRoute(old);
    _opened = route;
    nav.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    return ValueListenableBuilder(
      valueListenable: c.visible,
      builder: (context, visible, child) =>
          TickerMode(enabled: visible && _shown, child: child!),
      child: MaterialApp(
        title: 'ذكِّر',
        navigatorKey: _navigator,
        debugShowCheckedModeBanner: false,
        // Egypt's Arabic is the variant whose pickers use Arabic-Indic digits.
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: _light,
        darkTheme: _dark,
        themeMode: c.themeMode,
        builder: (context, child) => AnnotatedRegion(
          value: Theme.of(context).appBarTheme.systemOverlayStyle!,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: child!,
          ),
        ),
        home: c.onboarded ? const Shell() : const OnboardingScreen(),
      ),
    );
  }
}
