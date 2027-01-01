import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import 'package:dhakkir/app/dependencies.dart';
import 'package:dhakkir/core/settings/app_settings.dart';
import 'package:dhakkir/app/desktop/autostart.dart';
import 'package:dhakkir/features/reminders/data/desktop_engine.dart';
import 'package:dhakkir/app/desktop/tray.dart';

/// Window, tray icon, single instance and start-at-login.
///
/// Single instance, the initial window size and not showing the window under
/// `--hidden` live in the native runners.
class DesktopHost with WindowListener {
  DesktopHost._(this._deps, this._engine);

  static const _runner = MethodChannel('dhakkir/window');

  final AppDependencies _deps;
  final DesktopEngine _engine;
  late final Tray _tray;
  bool? _autostart;
  bool _quitting = false;

  static Future<void> start(
    AppDependencies deps,
    DesktopEngine engine, {
    required bool hidden,
  }) async {
    final host = DesktopHost._(deps, engine);
    await host._start(hidden);
  }

  Future<void> _start(bool hidden) async {
    await windowManager.ensureInitialized();
    await windowManager.setMinimumSize(const Size(420, 640));
    await windowManager.setPreventClose(true);
    windowManager.addListener(this);
    if (hidden) _deps.visibility.value = false;
    // A second launch asks the running instance to come forward.
    _runner.setMethodCallHandler((call) async {
      if (call.method == 'activate') await _show();
    });
    // That may have happened before the handler above existed.
    if (hidden && await windowManager.isVisible()) {
      _deps.visibility.value = true;
    }

    _tray = Tray(
      TrayActions(
        open: () => unawaited(_show()),
        remindNow: () => unawaited(_deps.reminders.remindNow()),
        togglePause: () {
          final reminders = _deps.reminders;
          unawaited(
            reminders.state.isPaused
                ? reminders.resume()
                : reminders.pauseFor(const Duration(hours: 1)),
          );
        },
        quit: () => unawaited(_quit()),
      ),
    );
    // Never waited for: at login the tray host may be missing or not answer
    // yet, and the app has to come up regardless.
    unawaited(_tray.start().catchError((Object _) {}));

    _engine.onShowApp = () => unawaited(_show());
    _engine.isDark = () => switch (_deps.settings.state.appearance) {
      Appearance.dark => true,
      Appearance.light => false,
      Appearance.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };
    _deps.reminders.stream.listen((_) => _sync());
    _sync();

    if (hidden) unawaited(_ensureReachable());
  }

  void _sync() {
    final state = _deps.reminders.state;
    unawaited(_tray.setPaused(state.isPaused));
    final wanted = state.config.launchAtStartup;
    if (wanted == _autostart) return;
    _autostart = wanted;
    unawaited(setLaunchAtStartup(wanted));
  }

  Future<bool> get _trayAvailable => _tray.available.timeout(
    const Duration(seconds: 2),
    onTimeout: () => false,
  );

  /// Started hidden but no tray ever showed up: minimise, so that the app can
  /// still be reached. The tray host may lag behind at login.
  Future<void> _ensureReachable() async {
    for (var i = 0; i < 30; i++) {
      if (await _trayAvailable) return;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    if (await windowManager.isVisible()) return;
    await windowManager.show(inactive: true);
    await windowManager.minimize();
  }

  Future<void> _show() async {
    _deps.visibility.value = true;
    if (await windowManager.isMinimized()) await windowManager.restore();
    await windowManager.show();
    await windowManager.focus();
  }

  Future<void> _hide() async {
    _deps.visibility.value = false;
    final tray = await _trayAvailable;
    // Opened again in the meantime.
    if (_deps.visibility.value) return;
    if (tray) {
      await windowManager.hide();
    } else {
      await windowManager.minimize();
    }
  }

  Future<void> _quit() async {
    if (_quitting) return;
    _quitting = true;
    // Whatever goes wrong below, «خروج» really quits.
    Timer(const Duration(seconds: 3), () => exit(0));
    await _engine.dispose();
    await _tray.dispose();
    await windowManager.setPreventClose(false);
    await windowManager.destroy();
  }

  @override
  void onWindowClose() {
    if (!_quitting) unawaited(_hide());
  }

  @override
  void onWindowMinimize() => _deps.visibility.value = false;

  @override
  void onWindowRestore() => _deps.visibility.value = true;

  @override
  void onWindowFocus() => _deps.visibility.value = true;
}
