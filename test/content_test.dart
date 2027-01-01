import 'dart:io';

import 'package:dhakkir/features/adhkar/domain/adhkar_library.dart';
import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_support.dart';

void main() {
  late AdhkarLibrary library;
  late List<Reminder> reminders;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final (deps, _, _) = await makeApp();
    library = deps.library.state.library;
    reminders = deps.reminders.state.catalogue;
  });

  void expectFile(String path) {
    final f = File(path);
    expect(f.existsSync() && f.lengthSync() > 0, isTrue, reason: path);
  }

  test('groups are unique, used, and resolve', () {
    final ids = library.groups.map((g) => g.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(library.categories.map((c) => c.group).toSet(), ids.toSet());
  });

  test('categories and items are complete', () {
    expect(library.categories.length, 132);
    expect(library.categories.map((c) => c.id).toSet().length, 132);
    expect(library.category(AdhkarLibrary.morningEveningId), isNotNull);
    expect(library.category(AdhkarLibrary.sleepId), isNotNull);
    var total = 0;
    for (final c in library.categories) {
      expect(c.title.trim(), isNotEmpty);
      expect(c.items, isNotEmpty);
      expect(
        c.items.map((i) => i.id).toSet().length,
        c.items.length,
        reason: 'category ${c.id}',
      );
      for (final i in c.items) {
        total++;
        expect(i.text.trim(), isNotEmpty, reason: '${c.id}/${i.id}');
        expect(i.count, greaterThanOrEqualTo(1));
        if (i.audio != null) expectFile(i.audio!);
      }
    }
    expect(total, 267);
  });

  test('reminders are complete', () {
    expect(reminders.map((r) => r.id).toSet().length, reminders.length);
    // The ones the app was asked for by name.
    expect(
      reminders.map((r) => r.id),
      containsAll([
        'salli', 'salawat', 'subhanallah', 'alhamdulillah', 'takbir', //
        'tahlil', 'astaghfirullah', 'hawqala', 'tasbih', 'azeem',
      ]),
    );
    // A reminder says the dhikr itself, never how many times to repeat it.
    for (final r in reminders) {
      expect(r.text, isNot(contains(RegExp('مرة|مرات|مرّ|مَرّ|ثلاث|مائة'))));
    }
    for (final r in reminders) {
      expect(r.prompt.trim(), isNotEmpty);
      expect(r.text.trim(), isNotEmpty);
      expect(r.audio, 'assets/audio/reminders/${r.id}.mp3');
      expectFile(r.audio);
    }
  });
}
