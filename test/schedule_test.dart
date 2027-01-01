import 'dart:convert';
import 'dart:io';

import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final vectors =
      jsonDecode(File('test/fixtures/schedule_vectors.json').readAsStringSync())
          as List;
  for (final v in vectors.cast<Map>()) {
    test(v['name'], () {
      final config = ReminderConfig.fromJson({
        'reminderIds': ['x'],
        ...(v['config'] as Map).cast<String, Object?>(),
      });
      final expected = v['expected'] as String?;
      expect(
        config.nextFire(DateTime.parse(v['from'] as String)),
        expected == null ? null : DateTime.parse(expected),
      );
    });
  }

  test('config survives a JSON round trip', () {
    const c = ReminderConfig(
      mode: ReminderMode.fixedTimes,
      reminderIds: ['a'],
      volume: 1,
    );
    expect(ReminderConfig.decode(c.encode()).toJson(), c.toJson());
  });

  test('Arabic number agreement', () {
    expect(arMinutes(1), 'دقيقة');
    expect(arMinutes(5), '٥ دقائق');
    expect(arMinutes(15), '١٥ دقيقة');
    expect(arMinutes(120), 'ساعتين');
    expect(arTime(785), '١:٠٥ م');
  });
}
