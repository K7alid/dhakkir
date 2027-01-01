import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show DynamicLibrary, DynamicLibraryExtension, Void;
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:dhakkir/core/audio/audio_service.dart';
import 'package:dhakkir/features/reminders/domain/reminder_engine.dart';
import 'package:dhakkir/features/reminders/domain/popup_exit.dart';

/// A running popup card.
abstract class PopupHandle {
  Future<int> get exitCode;
  void kill();
}

/// Returns null when no popup could be started.
typedef PopupLauncher = Future<PopupHandle?> Function(String payload);

class _ProcessPopup implements PopupHandle {
  _ProcessPopup(this._process);
  final Process _process;
  @override
  Future<int> get exitCode => _process.exitCode;
  @override
  void kill() => _process.kill();
}

Future<PopupHandle?> _launchPopupProcess(String payload) async {
  try {
    final p = await Process.start(Platform.resolvedExecutable, [
      '--popup',
      payload,
    ]);
    p.stdout.drain<void>().ignore();
    p.stderr.drain<void>().ignore();
    return _ProcessPopup(p);
  } catch (_) {
    return null;
  }
}

/// glibc reads the timezone once per process; this makes it look again, so that
/// fixed times and quiet hours follow a traveller.
final void Function() _reloadTimezone = Platform.isLinux
    ? DynamicLibrary.process().lookupFunction<Void Function(), void Function()>(
        'tzset',
      )
    : () {};

/// Scheduler living in the app process, which stays alive in the tray.
///
/// A coarse periodic check copes with suspend and clock changes; a one-shot
/// timer makes the last few seconds precise.
class DesktopEngine implements ReminderEngine {
  DesktopEngine(
    this.audio, {
    DateTime Function()? clock,
    PopupLauncher? popup,
    Random? random,
  }) : _now = clock ?? DateTime.now,
       _launch = popup ?? _launchPopupProcess,
       _random = random ?? Random();

  static const checkEvery = Duration(seconds: 15);
  static const maxLateness = Duration(minutes: 10);
  static const _lastKey = 'desktop.lastReminder';
  static const _pausedKey = 'desktop.pausedUntilMs';

  final AudioService audio;
  final DateTime Function() _now;
  final PopupLauncher _launch;
  final Random _random;

  /// Theme of the popup card; set by the desktop host.
  bool Function()? isDark;

  /// Brings the main window up; set by the desktop host.
  void Function()? onShowApp;

  final _status = ValueNotifier(const EngineStatus());
  final _open = StreamController<String>.broadcast();

  ReminderConfig? _config;
  List<Reminder> _catalogue = const [];
  DateTime? _next;
  DateTime? _pausedUntil;

  /// The due time of the last scheduled reminder.
  DateTime? _rung;

  /// Wall clock and timezone at the previous check.
  DateTime? _seen;
  Duration? _offset;
  String? _last;
  Timer? _periodic;
  Timer? _precise;
  PopupHandle? _popup;
  int _popupSerial = 0;
  SharedPreferences? _prefs;

  @override
  ValueListenable<EngineStatus> get status => _status;

  @override
  Stream<String> get onOpenReminder => _open.stream;

  @override
  Future<void> init() async {
    final prefs = _prefs = await SharedPreferences.getInstance();
    _last = prefs.getString(_lastKey);
    final ms = prefs.getInt(_pausedKey);
    if (ms != null) {
      final until = DateTime.fromMillisecondsSinceEpoch(ms);
      if (until.isAfter(_now())) _pausedUntil = until;
    }
    _publish();
  }

  @override
  Future<void> apply(ReminderConfig config, List<Reminder> catalogue) async {
    final old = _config;
    _config = config;
    _catalogue = catalogue;
    _reschedule();
    _periodic ??= Timer.periodic(checkEvery, (_) => _tick());
    // What was just switched off also stops right now.
    if (old == null) return;
    if (old.enabled && !config.enabled) {
      await _silence();
    } else if (old.playSound && !config.playSound) {
      await audio.stop();
    }
  }

  @override
  Future<void> fireNow([String? reminderId]) async {
    final reminder =
        _catalogue.where((r) => r.id == reminderId).firstOrNull ?? _pick();
    if (reminder == null) return;
    _reschedule();
    await _deliver(reminder);
  }

  @override
  Future<void> pauseUntil(DateTime? until) async {
    final paused = until != null && until.isAfter(_now()) ? until : null;
    final saved = _setPaused(paused);
    _reschedule();
    if (paused != null) await _silence();
    await saved;
  }

  @override
  Future<void> requestPermission(EnginePermission permission) async {}

  @override
  Future<void> refresh() async => _tick();

  /// Stops timers, the popup and any sound. Used when quitting.
  Future<void> dispose() async {
    _periodic?.cancel();
    _periodic = null;
    _precise?.cancel();
    await _silence();
  }

  Future<void> _setPaused(DateTime? until) async {
    _pausedUntil = until;
    await _save(
      (prefs) => until == null
          ? prefs.remove(_pausedKey)
          : prefs.setInt(_pausedKey, until.millisecondsSinceEpoch),
    );
  }

  /// A full disk must not cost a reminder.
  Future<void> _save(Future<bool> Function(SharedPreferences) write) async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await write(prefs);
    } catch (_) {}
  }

  DateTime? _compute(DateTime now) {
    final paused = _pausedUntil;
    final from = paused != null && paused.isAfter(now) ? paused : now;
    final next = _config?.nextFire(from);
    // A clock corrected by a few seconds must not ring a fixed time twice.
    if (next != null &&
        _config?.mode == ReminderMode.fixedTimes &&
        next == _rung &&
        next.difference(from) <= maxLateness) {
      return _config?.nextFire(next);
    }
    return next;
  }

  void _reschedule() {
    final now = _now();
    _seen = now;
    _offset = now.timeZoneOffset;
    _next = _compute(now);
    _publish();
    _armPrecise();
  }

  /// An exception escaping a periodic timer in the root zone ends it for good,
  /// and with it every later reminder.
  void _tick() {
    try {
      _check();
    } catch (e, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: e,
          stack: stack,
          library: 'dhakkir reminders',
        ),
      );
    }
  }

  void _check() {
    _reloadTimezone();
    final now = _now();
    final seen = _seen;
    _seen = now;
    if (seen != null &&
        _pausedUntil != null &&
        seen.difference(now) > const Duration(minutes: 1)) {
      // The clock was moved back: keep the length of the pause.
      unawaited(_setPaused(_pausedUntil!.add(now.difference(seen))));
    }
    final moved = _offset != null && _offset != now.timeZoneOffset;
    _offset = now.timeZoneOffset;
    final paused = _pausedUntil;
    if (paused != null && !now.isBefore(paused)) unawaited(_setPaused(null));

    var next = _next;
    if (next != null) {
      // The clock was moved back: do not wait for the old wall-clock time.
      final candidate = _compute(now);
      if (candidate != null &&
          (candidate.isBefore(next) || moved && now.isBefore(next))) {
        next = candidate;
      }
      _next = next;
    }
    if (next != null && !now.isBefore(next)) {
      final late = now.difference(next);
      _rung = next;
      _next = _compute(now);
      if (late <= maxLateness) {
        final reminder = _pick();
        if (reminder != null) unawaited(_deliver(reminder));
      }
    }
    _publish();
    _armPrecise();
  }

  void _armPrecise() {
    _precise?.cancel();
    final next = _next;
    if (next == null) return;
    final wait = next.difference(_now());
    if (wait <= checkEvery) {
      _precise = Timer(wait.isNegative ? Duration.zero : wait, _tick);
    }
  }

  void _publish() {
    final s = _status.value;
    if (s.nextFire == _next && s.pausedUntil == _pausedUntil) return;
    _status.value = EngineStatus(nextFire: _next, pausedUntil: _pausedUntil);
  }

  Reminder? _pick() {
    final ids = _config?.reminderIds ?? const <String>[];
    var pool = _catalogue.where((r) => ids.contains(r.id)).toList();
    if (pool.isEmpty) pool = _catalogue;
    if (pool.isEmpty) return null;
    if (_config?.order == ReminderOrder.sequential) {
      final lastIndex = _catalogue.indexWhere((r) => r.id == _last);
      return pool.where((r) => _catalogue.indexOf(r) > lastIndex).firstOrNull ??
          pool.first;
    }
    if (pool.length > 1) pool = pool.where((r) => r.id != _last).toList();
    return pool[_random.nextInt(pool.length)];
  }

  Future<void> _deliver(Reminder reminder) async {
    final config = _config;
    if (config == null) return;
    _last = reminder.id;
    unawaited(_save((prefs) => prefs.setString(_lastKey, reminder.id)));
    _closePopup();
    final serial = _popupSerial;
    if (config.playSound) {
      try {
        await audio.play(reminder.audio, volume: config.volume);
      } catch (_) {
        // The card still reminds.
      }
    }
    // Paused, replaced or quit while the player was starting.
    if (serial != _popupSerial || !config.showPopup) return;
    final popup = await _launch(
      base64Url.encode(
        utf8.encode(
          jsonEncode({
            'prompt': reminder.prompt,
            'text': reminder.text,
            'seconds': config.popupSeconds,
            'dark': isDark?.call() ?? false,
          }),
        ),
      ),
    );
    if (popup == null) return;
    // A newer reminder or a pause arrived while the process was starting.
    if (serial != _popupSerial) return popup.kill();
    _popup = popup;
    unawaited(
      popup.exitCode.then((code) async {
        // Replaced or killed popups say nothing about the user's wishes.
        if (serial != _popupSerial) return;
        _popup = null;
        switch (code) {
          case popupDismissed:
            await audio.stop();
          case popupOpenApp:
            onShowApp?.call();
            _open.add(reminder.id);
          case popupPauseHour:
            await pauseUntil(_now().add(const Duration(hours: 1)));
        }
      }),
    );
  }

  void _closePopup() {
    _popupSerial++;
    _popup?.kill();
    _popup = null;
  }

  Future<void> _silence() async {
    _closePopup();
    await audio.stop();
  }
}
