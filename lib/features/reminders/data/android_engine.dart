import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:dhakkir/features/reminders/domain/reminder_engine.dart';

/// Talks to the Kotlin side, which schedules and delivers reminders by itself
/// and needs no Flutter engine to do so.
class AndroidEngine implements ReminderEngine {
  static const _channel = MethodChannel('dhakkir/reminders');

  final _status = ValueNotifier(const EngineStatus());

  /// Opened from a popup before anyone was listening.
  String? _pendingOpen;
  late final StreamController<String> _open =
      StreamController<String>.broadcast(
        onListen: () {
          final id = _pendingOpen;
          _pendingOpen = null;
          if (id != null) _open.add(id);
        },
      );

  @override
  ValueListenable<EngineStatus> get status => _status;

  @override
  Stream<String> get onOpenReminder => _open.stream;

  @override
  Future<void> init() async {
    _channel.setMethodCallHandler((call) async {
      final args = call.arguments as Map;
      switch (call.method) {
        case 'statusChanged':
          _setStatus(args);
        case 'openReminder':
          _emitOpen(args['id'] as String);
      }
    });
    await refresh();
    final id = await _channel.invokeMethod<String>('takeLaunchReminder');
    if (id != null) _emitOpen(id);
  }

  @override
  Future<void> apply(ReminderConfig config, List<Reminder> catalogue) =>
      _channel.invokeMethod('apply', {
        'config': config.encode(),
        'catalogue': jsonEncode([for (final r in catalogue) r.toJson()]),
      });

  @override
  Future<void> fireNow([String? reminderId]) =>
      _channel.invokeMethod('fireNow', {'id': reminderId});

  @override
  Future<void> pauseUntil(DateTime? until) => _channel.invokeMethod(
    'pauseUntil',
    {'ms': until?.millisecondsSinceEpoch},
  );

  @override
  Future<void> requestPermission(EnginePermission permission) =>
      _channel.invokeMethod('requestPermission', {'name': permission.name});

  @override
  Future<void> refresh() async =>
      _setStatus((await _channel.invokeMethod<Map>('getStatus'))!);

  void _emitOpen(String id) =>
      _open.hasListener ? _open.add(id) : _pendingOpen = id;

  void _setStatus(Map<Object?, Object?> s) {
    DateTime? time(String key) => switch (s[key]) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => null,
    };
    final granted = s['permissions'] as Map;
    _status.value = EngineStatus(
      nextFire: time('nextFireMs'),
      pausedUntil: time('pausedUntilMs'),
      permissions: {
        for (final p in EnginePermission.values)
          if (granted[p.name] case final bool value) p: value,
      },
    );
  }
}
