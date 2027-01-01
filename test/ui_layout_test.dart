import 'package:dhakkir/features/adhkar/domain/adhkar_library.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:dhakkir/features/reminders/domain/reminder_engine.dart';
import 'package:dhakkir/core/art/sky.dart';
import 'package:dhakkir/features/adhkar/presentation/screens/reader_screen.dart';
import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_support.dart';

/// Overflow is reported as an exception, so walking the screens is the test.
void main() {
  late AdhkarLibrary library;
  late List<Reminder> reminders;
  setUpAll(() async {
    await loadFonts();
    final (deps, _, _) = await makeApp();
    library = deps.library.state.library;
    reminders = deps.reminders.state.catalogue;
  });

  const permissions = {
    EnginePermission.notifications: false,
    EnginePermission.exactAlarm: true,
    EnginePermission.batteryUnrestricted: false,
    EnginePermission.overlay: false,
  };

  Future<void> sweep(WidgetTester t, {bool scrollable = true}) async {
    await t.pumpAndSettle();
    final lists = find.byType(Scrollable).hitTestable();
    for (var i = 0; scrollable && i < 6; i++) {
      if (lists.evaluate().isEmpty) break;
      await t.drag(lists.last, const Offset(0, -500), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(t.takeException(), isNull);
  }

  for (final (name, size, scale) in const [
    ('small phone, large text', Size(360, 740), 1.3),
    ('tablet upright', Size(840, 1100), 1.3),
    ('desktop', Size(1280, 800), 1.0),
  ]) {
    testWidgets('nothing overflows: $name', (t) async {
      setView(t, size, textScale: scale);
      final (c, _, _) = await makeApp(
        config: ReminderConfig(
          intervalMinutes: 95,
          reminderIds: [for (final r in reminders) r.id],
        ),
        prefs: {
          'favorites': ['1', '5'],
        },
        status: EngineStatus(
          nextFire: DateTime.now().add(const Duration(minutes: 80)),
          permissions: permissions,
        ),
      );
      await t.pumpWidget(app(c));
      await sweep(t);
      for (final tab in const ['الأذكار', 'التذكير', 'الإعدادات']) {
        await t.tap(find.text(tab).last);
        await sweep(t);
      }
      await c.reminders.update(
        c.reminders.state.config.copyWith(mode: ReminderMode.fixedTimes),
      );
      await t.tap(find.text('التذكير').last);
      await sweep(t);

      for (final id in [1, 5]) {
        openReader(
          t.element(find.byType(Scaffold).first),
          library.category(id)!,
        );
        await sweep(t);
        await t.tap(find.byTooltip('رجوع'));
        await t.pumpAndSettle();
      }
    });
  }

  testWidgets('nothing overflows: onboarding on a small phone', (t) async {
    setView(t, const Size(360, 640), textScale: 1.3);
    final (c, _, _) = await makeApp(
      onboarded: false,
      status: const EngineStatus(permissions: permissions),
    );
    await t.pumpWidget(app(c));
    await sweep(t);
    for (var i = 0; i < 2; i++) {
      await t.tap(find.text('التالي'));
      await sweep(t);
    }
  });

  test('words on the sky stay readable at every hour', () {
    for (var h = 0.0; h < 24; h += .1) {
      final s = Sky.atHour(h);
      for (final f in const [.45, .55]) {
        expect(
          contrast(s.text, s.colorAt(f)),
          greaterThan(3.5),
          reason: 'hour $h at $f',
        );
      }
    }
  });
}
