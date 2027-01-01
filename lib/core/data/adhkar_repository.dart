import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/adhkar.dart';

class AdhkarRepository {
  AdhkarRepository({
    required this.groups,
    required this.categories,
    required this.reminders,
  });

  final List<AdhkarGroup> groups;
  final List<AdhkarCategory> categories;
  final List<Reminder> reminders;

  static const morningEveningId = 1;
  static const sleepId = 2;

  static Future<AdhkarRepository> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    final adhkar =
        jsonDecode(await b.loadString('assets/data/adhkar.json')) as Map;
    final reminders =
        jsonDecode(await b.loadString('assets/data/reminders.json')) as Map;
    List<T> list<T>(Object? v, T Function(Map<String, Object?>) f) =>
        [for (final e in v as List) f((e as Map).cast<String, Object?>())];
    return AdhkarRepository(
      groups: list(adhkar['groups'], AdhkarGroup.fromJson),
      categories: list(adhkar['categories'], AdhkarCategory.fromJson),
      reminders: list(reminders['reminders'], Reminder.fromJson),
    );
  }

  Reminder? reminder(String id) {
    for (final r in reminders) {
      if (r.id == id) return r;
    }
    return null;
  }

  AdhkarCategory? category(int id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }
}
