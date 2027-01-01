import 'package:dhakkir/features/adhkar/domain/adhkar_library.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:dhakkir/features/reminders/domain/reminder_engine.dart';
import 'package:dhakkir/core/widgets/clock.dart';
import 'package:dhakkir/features/reminders/domain/journey.dart';
import 'package:dhakkir/features/adhkar/domain/search_adhkar.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/counter_arch.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/dhikr_page.dart';
import 'package:dhakkir/features/adhkar/presentation/screens/reader_screen.dart';
import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_support.dart';

void main() {
  late AdhkarLibrary library;
  late List<Reminder> reminders;
  setUpAll(() async {
    await loadFonts();
    final (deps, _, _) = await makeApp();
    library = deps.library.state.library;
    reminders = deps.reminders.state.catalogue;
  });

  testWidgets('tapping counts down, then moves to the next dhikr', (t) async {
    setView(t, const Size(412, 915));
    final (c, _, _) = await makeApp();
    await t.pumpWidget(app(c));
    final category = library.categories.firstWhere(
      (c) => c.items
          .take(c.items.length - 1)
          .any((d) => d.count > 1 && d.count < 12),
    );
    final at = category.items.indexWhere((d) => d.count > 1 && d.count < 12);
    final count = category.items[at].count;
    openReader(t.element(find.byType(Scaffold).first), category, start: at);
    await t.pumpAndSettle();

    CounterArch arch() => t.widget(find.byType(CounterArch));
    expect(arch().total, count);
    await t.tap(find.byType(CounterArch));
    await t.pump();
    expect(arch().done, 1);
    // The text itself counts too.
    await t.tap(find.byType(DhikrPage));
    await t.pump();
    expect(arch().done, 2);
    for (var i = 2; i < count; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pump();
    }
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    expect(
      t.widget<DhikrPage>(find.byType(DhikrPage)).dhikr,
      category.items[at + 1],
    );
    expect(arch().done, 0);

    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pumpAndSettle();
    expect(arch().done, count);
  });

  testWidgets('choosing an interval reschedules at once', (t) async {
    setView(t, const Size(412, 915));
    final (c, engine, _) = await makeApp();
    await t.pumpWidget(app(c));
    await t.tap(find.text('التذكير').last);
    await t.pumpAndSettle();
    engine.applied.clear();
    await t.tap(find.text('ساعتان'));
    await t.pumpAndSettle();
    expect(engine.applied.single.intervalMinutes, 120);
    await t.tap(find.text('أوقات محددة'));
    await t.pumpAndSettle();
    expect(engine.applied.last.mode, ReminderMode.fixedTimes);
  });

  testWidgets('onboarding adjusts reminders that already run', (t) async {
    setView(t, const Size(412, 915));
    final (c, engine, _) = await makeApp(
      onboarded: false,
      status: const EngineStatus(
        permissions: {EnginePermission.notifications: false},
      ),
    );
    engine.applied.clear();
    await t.pumpWidget(app(c));
    await t.tap(find.text('التالي'));
    await t.pumpAndSettle();
    await t.tap(find.text('ساعة'));
    await t.pump();
    expect(engine.applied.single.intervalMinutes, 60);
    await t.tap(find.text('التالي'));
    await t.pumpAndSettle();
    await t.tap(find.text('السماح'));
    expect(engine.requested, [EnginePermission.notifications]);
    await t.tap(find.text('تم'));
    await t.pumpAndSettle();
    expect(c.settings.state.onboarded, isTrue);
  });

  testWidgets('home fires, pauses and opens a reminder', (t) async {
    setView(t, const Size(412, 915));
    final (c, engine, audio) = await makeApp(
      status: EngineStatus(
        nextFire: DateTime.now().add(const Duration(minutes: 9)),
      ),
    );
    await t.pumpWidget(app(c));
    await t.tap(find.text('ذكّرني الآن'));
    expect(engine.fired, 1);
    await t.tap(find.text('صمت لساعة'));
    await t.pumpAndSettle();
    expect(engine.status.value.pausedUntil, isNotNull);
    await t.tap(find.text('استئناف التذكير'));
    await t.pumpAndSettle();
    expect(engine.status.value.pausedUntil, isNull);

    engine.opens.add(reminders.first.id);
    await t.pumpAndSettle();
    expect(find.text(reminders.first.text), findsOneWidget);
    await t.tap(find.text('استماع'));
    expect(audio.playing.value, reminders.first.audio);
  });

  testWidgets('a hidden window stops the clock', (t) async {
    setView(t, const Size(412, 915));
    final (c, _, _) = await makeApp(
      status: EngineStatus(
        nextFire: DateTime.now().add(const Duration(minutes: 9)),
      ),
    );
    await t.pumpWidget(app(c));
    await t.pumpAndSettle();
    var beats = 0;
    uiNow = () {
      beats++;
      return DateTime.now();
    };
    addTearDown(() => uiNow = DateTime.now);
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(beats, greaterThanOrEqualTo(3));
    c.visibility.value = false;
    await t.pump();
    beats = 0;
    await t.pump(const Duration(minutes: 1));
    expect(beats, 0);
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  test('search ignores tashkeel and letter variants', () {
    final index = SearchIndex(library.categories);
    final plain = index.find('سبحان الله');
    expect(plain.adhkar, isNotEmpty);
    expect(index.find('سُبْحَانَ اللَّهِ').adhkar.length, plain.adhkar.length);
    expect(
      index.find('اذكار النوم').categories.map((c) => c.id),
      contains(AdhkarLibrary.sleepId),
    );
    // The highlighted stretch is the original, marks and all.
    final f = Folded('قُلْ هُوَ اللَّهُ أَحَدٌ');
    final (a, b) = f.origin(f.plain.indexOf('احد'), 3);
    expect(f.text.substring(a, b), 'أَحَدٌ');
  });

  test('the sun starts where the wait began', () {
    final now = DateTime(2027, 1, 1, 14, 10);
    const every = ReminderConfig(intervalMinutes: 30);
    expect(
      journeyStart(every, DateTime(2027, 1, 1, 14, 30), now),
      DateTime(2027, 1, 1, 14),
    );
    // Held back by quiet hours: the wait began when they did.
    expect(
      journeyStart(every, DateTime(2027, 1, 2, 6), DateTime(2027, 1, 2, 1)),
      DateTime(2027, 1, 1, 23),
    );
    const fixed = ReminderConfig(
      mode: ReminderMode.fixedTimes,
      fixedTimes: [480, 960],
    );
    expect(
      journeyStart(fixed, DateTime(2027, 1, 1, 16), now),
      DateTime(2027, 1, 1, 8),
    );
    expect(countdown(const Duration(minutes: 4, seconds: 5)), '٤:٠٥');
    expect(countdown(const Duration(hours: 2, seconds: 9)), '٢:٠٠:٠٩');
  });
}
