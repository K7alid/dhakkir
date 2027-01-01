import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:dhakkir/features/reminders/domain/reminder_repository.dart';

/// Catalogue from the bundled JSON, settings from shared preferences.
class AssetReminderRepository implements ReminderRepository {
  AssetReminderRepository(this._bundle, this._prefs);

  static const _key = 'reminderConfig';

  final AssetBundle _bundle;
  final SharedPreferences _prefs;
  List<Reminder>? _catalogue;

  @override
  Future<List<Reminder>> catalogue() async => _catalogue ??= [
    for (final r
        in (jsonDecode(await _bundle.loadString('assets/data/reminders.json'))
                as Map)['reminders']
            as List)
      Reminder.fromJson((r as Map).cast<String, Object?>()),
  ];

  @override
  Future<ReminderConfig> loadConfig() async {
    final raw = _prefs.getString(_key);
    return raw == null
        ? ReminderConfig(reminderIds: [for (final r in await catalogue()) r.id])
        : ReminderConfig.decode(raw);
  }

  @override
  Future<void> saveConfig(ReminderConfig config) =>
      _prefs.setString(_key, config.encode());
}
