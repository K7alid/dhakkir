import 'dart:convert';

import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:dhakkir/features/reminders/domain/reminder_engine.dart';
import 'package:dhakkir/core/audio/android_audio.dart';
import 'package:dhakkir/features/reminders/data/android_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const reminders = MethodChannel('dhakkir/reminders');
  const audio = MethodChannel('dhakkir/audio');
  final calls = <MethodCall>[];
  final due = DateTime(2027, 1, 1, 10, 15);
  String? launchReminder;

  /// A call from Kotlin.
  Future<void> native(MethodChannel channel, String method, Object? args) =>
      messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );

  setUp(() {
    calls.clear();
    launchReminder = null;
    messenger.setMockMethodCallHandler(reminders, (call) async {
      calls.add(call);
      return switch (call.method) {
        'getStatus' => {
          'nextFireMs': due.millisecondsSinceEpoch,
          'pausedUntilMs': null,
          'permissions': {'notifications': true, 'overlay': false},
        },
        'takeLaunchReminder' => launchReminder,
        _ => null,
      };
    });
    messenger.setMockMethodCallHandler(audio, (call) async {
      calls.add(call);
      return null;
    });
  });

  test('reads status on start and follows changes', () async {
    final engine = AndroidEngine();
    await engine.init();
    expect(engine.status.value.nextFire, due);
    expect(engine.status.value.permissions, {
      EnginePermission.notifications: true,
      EnginePermission.overlay: false,
    });

    await native(reminders, 'statusChanged', {
      'nextFireMs': null,
      'pausedUntilMs': due.millisecondsSinceEpoch,
      'permissions': {'exactAlarm': true},
    });
    expect(engine.status.value.nextFire, null);
    expect(engine.status.value.pausedUntil, due);
    expect(engine.status.value.permissions, {
      EnginePermission.exactAlarm: true,
    });
  });

  test('apply sends JSON that Kotlin can read', () async {
    const config = ReminderConfig(reminderIds: ['a'], intervalMinutes: 5);
    const reminder = Reminder(id: 'a', prompt: 'p', text: 't', audio: 'x.mp3');
    await AndroidEngine().apply(config, [reminder]);
    final args = calls.single.arguments as Map;
    expect(
      ReminderConfig.decode(args['config'] as String).toJson(),
      config.toJson(),
    );
    expect(jsonDecode(args['catalogue'] as String), [reminder.toJson()]);
  });

  test('arguments of the small calls', () async {
    final engine = AndroidEngine();
    await engine.fireNow('a');
    await engine.fireNow();
    await engine.pauseUntil(due);
    await engine.pauseUntil(null);
    await engine.requestPermission(EnginePermission.batteryUnrestricted);
    expect(
      [for (final c in calls) c.arguments],
      [
        {'id': 'a'},
        {'id': null},
        {'ms': due.millisecondsSinceEpoch},
        {'ms': null},
        {'name': 'batteryUnrestricted'},
      ],
    );
  });

  test(
    'a reminder that launched the app waits for the first listener',
    () async {
      launchReminder = 'a';
      final engine = AndroidEngine();
      await engine.init();
      final opened = <String>[];
      engine.onOpenReminder.listen(opened.add);
      await native(reminders, 'openReminder', {'id': 'b'});
      await pumpEventQueue();
      expect(opened, ['a', 'b']);
    },
  );

  test('audio reports the clip until it finishes', () async {
    final player = AndroidAudio();
    await player.play('one.mp3', volume: 0.5);
    await player.play('two.mp3');
    expect(calls.first.arguments, {'asset': 'one.mp3', 'volume': 0.5});
    await native(audio, 'finished', {'asset': 'one.mp3'});
    expect(player.playing.value, 'two.mp3');
    await native(audio, 'finished', {'asset': 'two.mp3'});
    expect(player.playing.value, null);
  });
}
