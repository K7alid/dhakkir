import 'dart:async';
import 'dart:convert';

import 'package:dhakkir/core/models/adhkar.dart';
import 'package:dhakkir/core/models/reminder_config.dart';
import 'package:dhakkir/core/services/audio_service.dart';
import 'package:dhakkir/platform/desktop/autostart.dart';
import 'package:dhakkir/platform/desktop/desktop_engine.dart';
import 'package:dhakkir/platform/desktop/popup_exit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Audio implements AudioService {
  final played = <String>[];
  int stops = 0;
  @override
  final ValueNotifier<String?> playing = ValueNotifier(null);
  @override
  Future<void> play(String asset, {double volume = 1}) async =>
      played.add(asset);
  @override
  Future<void> stop() async => stops++;
}

class _Popup implements PopupHandle {
  _Popup(this.data);
  final Map<String, Object?> data;
  final done = Completer<int>();
  bool killed = false;
  @override
  Future<int> get exitCode => done.future;
  @override
  void kill() => killed = true;
}

const _catalogue = [
  Reminder(id: 'a', prompt: 'p', text: 'A', audio: 'a.mp3'),
  Reminder(id: 'b', prompt: 'p', text: 'B', audio: 'b.mp3'),
  Reminder(id: 'c', prompt: 'p', text: 'C', audio: 'c.mp3'),
];

const _config = ReminderConfig(
    reminderIds: ['a', 'b', 'c'],
    intervalMinutes: 5,
    quietEnabled: false);

void main() {
  late _Audio audio;
  late List<_Popup> popups;
  late Duration jump;
  late DesktopEngine engine;
  late DateTime Function() now;

  Future<void> start(WidgetTester t,
      [ReminderConfig config = _config]) async {
    SharedPreferences.setMockInitialValues({});
    audio = _Audio();
    popups = [];
    jump = Duration.zero;
    now = () => t.binding.clock.now().add(jump);
    engine = DesktopEngine(audio, clock: () => now(), popup: (payload) async {
      final p = _Popup((jsonDecode(utf8.decode(base64Url.decode(payload)))
              as Map)
          .cast<String, Object?>());
      popups.add(p);
      return p;
    });
    await engine.init();
    await engine.apply(config, _catalogue);
  }

  testWidgets('fires on time, never twice in a row the same', (t) async {
    await start(t);
    final due = engine.status.value.nextFire!;
    await t.pump(const Duration(minutes: 4, seconds: 59));
    expect(popups, isEmpty);
    await t.pump(const Duration(seconds: 1));
    expect(popups, hasLength(1));
    expect(engine.status.value.nextFire,
        due.add(const Duration(minutes: 5)));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(minutes: 5));
    }
    expect(popups, hasLength(21));
    for (var i = 1; i < audio.played.length; i++) {
      expect(audio.played[i], isNot(audio.played[i - 1]));
    }
    await engine.dispose();
  });

  testWidgets('sequential order follows the catalogue', (t) async {
    await start(t, _config.copyWith(order: ReminderOrder.sequential));
    for (var i = 0; i < 4; i++) {
      await engine.fireNow();
    }
    expect(audio.played, ['a.mp3', 'b.mp3', 'c.mp3', 'a.mp3']);
    await engine.dispose();
  });

  testWidgets('a reminder over 10 minutes late is skipped', (t) async {
    await start(t);
    jump = const Duration(hours: 3);
    await t.pump(DesktopEngine.checkEvery);
    expect(popups, isEmpty);
    expect(engine.status.value.nextFire!.isAfter(now()), isTrue);
    // A few minutes late is still delivered, once.
    jump += const Duration(minutes: 12);
    await t.pump(DesktopEngine.checkEvery);
    expect(popups, hasLength(1));
    await engine.dispose();
  });

  testWidgets('clock moved back reschedules', (t) async {
    await start(t);
    jump = const Duration(days: -1);
    await t.pump(DesktopEngine.checkEvery);
    expect(engine.status.value.nextFire!.difference(now()),
        const Duration(minutes: 5));
    await engine.dispose();
  });

  testWidgets('popup outcomes', (t) async {
    await start(t);
    final opened = <String>[];
    engine.onOpenReminder.listen(opened.add);
    await engine.fireNow('b');
    final stops = audio.stops;
    popups.last.done.complete(popupDismissed);
    await t.pump();
    expect(audio.stops, stops + 1);

    await engine.fireNow('c');
    popups.last.done.complete(popupOpenApp);
    await t.pump();
    expect(opened, ['c']);

    await engine.fireNow();
    final replaced = popups.last;
    await engine.fireNow();
    expect(replaced.killed, isTrue);
    replaced.done.complete(popupPauseHour);
    await t.pump();
    expect(engine.status.value.pausedUntil, isNull);

    popups.last.done.complete(popupPauseHour);
    await t.pump();
    final until = engine.status.value.pausedUntil!;
    expect(until.difference(now()), const Duration(hours: 1));
    expect(engine.status.value.nextFire,
        until.add(const Duration(minutes: 5)));
    final count = popups.length;
    await t.pump(const Duration(hours: 1));
    expect(popups, hasLength(count));
    await t.pump(const Duration(minutes: 5));
    expect(popups, hasLength(count + 1));
    expect(engine.status.value.pausedUntil, isNull);
    await engine.dispose();
  });

  testWidgets('pause survives a restart', (t) async {
    await start(t);
    await engine.pauseUntil(now().add(const Duration(hours: 2)));
    await engine.dispose();
    final again = DesktopEngine(audio, clock: () => now());
    await again.init();
    expect(again.status.value.pausedUntil, isNotNull);
  });

  test('autostart entry quotes the path and starts hidden', () {
    expect(autostartEntry('/opt/my apps/100%/dhakkir'),
        contains('Exec="/opt/my apps/100%%/dhakkir" --hidden'));
  });
}
