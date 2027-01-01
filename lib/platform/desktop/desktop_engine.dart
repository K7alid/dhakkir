import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/models/adhkar.dart';
import '../../core/models/reminder_config.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/reminder_engine.dart';
import 'popup_exit.dart';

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
    final p = await Process.start(
        Platform.resolvedExecutable, ['--popup', payload]);
    p.stdout.drain<void>().ignore();
    p.stderr.drain<void>().ignore();
    return _ProcessPopup(p);
  } on ProcessException {
    return null;
  }
}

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
  })  : _now = clock ?? DateTime.now,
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
    _config = config;
    _catalogue = catalogue;
    _reschedule();
    _periodic ??= Timer.periodic(checkEvery, (_) => _tick());
  }

  @override
  Future<void> fireNow([String? reminderId]) async {
    final reminder = _catalogue.where((r) => r.id == reminderId).firstOrNull ??
        _pick();
    if (reminder == null) return;
    _reschedule();
    await _deliver(reminder);
  }

  @override
  Future<void> pauseUntil(DateTime? until) async {
    final paused = until != null && until.isAfter(_now()) ? until : null;
    await _setPaused(paused);
    _reschedule();
    if (paused != null) await _silence();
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
    final prefs = _prefs;
    if (prefs == null) return;
    if (until == null) {
      await prefs.remove(_pausedKey);
    } else {
      await prefs.setInt(_pausedKey, until.millisecondsSinceEpoch);
    }
  }

  DateTime? _compute(DateTime now) {
    final paused = _pausedUntil;
    return _config?.nextFire(
        paused != null && paused.isAfter(now) ? paused : now);
  }

  void _reschedule() {
    _next = _compute(_now());
    _publish();
    _armPrecise();
  }

  void _tick() {
    final now = _now();
    final paused = _pausedUntil;
    if (paused != null && !now.isBefore(paused)) unawaited(_setPaused(null));

    var next = _next;
    if (next != null) {
      // The clock was moved back: do not wait for the old wall-clock time.
      final candidate = _compute(now);
      if (candidate != null && candidate.isBefore(next)) next = candidate;
      _next = next;
    }
    if (next != null && !now.isBefore(next)) {
      final late = now.difference(next);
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
      return pool
              .where((r) => _catalogue.indexOf(r) > lastIndex)
              .firstOrNull ??
          pool.first;
    }
    if (pool.length > 1) pool = pool.where((r) => r.id != _last).toList();
    return pool[_random.nextInt(pool.length)];
  }

  Future<void> _deliver(Reminder reminder) async {
    final config = _config;
    if (config == null) return;
    _last = reminder.id;
    await _prefs?.setString(_lastKey, reminder.id);
    _closePopup();
    if (config.playSound) {
      await audio.play(reminder.audio, volume: config.volume);
    }
    if (!config.showPopup) return;
    final serial = ++_popupSerial;
    final popup = await _launch(base64Url.encode(utf8.encode(jsonEncode({
      'prompt': reminder.prompt,
      'text': reminder.text,
      'seconds': config.popupSeconds,
      'dark': isDark?.call() ?? false,
    }))));
    if (popup == null) return;
    // A newer reminder or a pause arrived while the process was starting.
    if (serial != _popupSerial) return popup.kill();
    _popup = popup;
    unawaited(popup.exitCode.then((code) async {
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
    }));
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
