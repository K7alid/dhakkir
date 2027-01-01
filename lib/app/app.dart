import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:dhakkir/core/lifecycle/app_visibility.dart';
import 'package:dhakkir/core/settings/app_settings.dart';
import 'package:dhakkir/core/settings/settings_cubit.dart';
import 'package:dhakkir/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:dhakkir/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:dhakkir/features/reminders/presentation/screens/reminder_view.dart';
import 'package:dhakkir/app/shell.dart';
import 'package:dhakkir/core/theme/theme.dart';

class DhakkirApp extends StatefulWidget {
  const DhakkirApp({super.key, required this.visibility});

  final AppVisibility visibility;

  @override
  State<DhakkirApp> createState() => _DhakkirAppState();
}

class _DhakkirAppState extends State<DhakkirApp> {
  final _navigator = GlobalKey<NavigatorState>();
  final _light = buildTheme(Brightness.light);
  final _dark = buildTheme(Brightness.dark);
  late final _reminders = context.read<RemindersCubit>();
  late final StreamSubscription<String> _opens;
  late final AppLifecycleListener _life;
  Route<void>? _opened;
  var _shown = true;

  @override
  void initState() {
    super.initState();
    _opens = _reminders.onOpenReminder.listen(_open);
    _life = AppLifecycleListener(
      onResume: _reminders.refresh,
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
    final r = _reminders.state.catalogue.where((r) => r.id == id).firstOrNull;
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
    final settings = context.watch<SettingsCubit>().state;
    return ValueListenableBuilder(
      valueListenable: widget.visibility,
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
        themeMode: switch (settings.appearance) {
          Appearance.system => ThemeMode.system,
          Appearance.light => ThemeMode.light,
          Appearance.dark => ThemeMode.dark,
        },
        builder: (context, child) => AnnotatedRegion(
          value: Theme.of(context).appBarTheme.systemOverlayStyle!,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: child!,
          ),
        ),
        home: settings.onboarded ? const Shell() : const OnboardingScreen(),
      ),
    );
  }
}
