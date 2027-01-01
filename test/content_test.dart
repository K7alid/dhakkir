import 'dart:convert';
import 'dart:io';

import 'package:dhakkir/core/data/adhkar_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads assets straight from the project folder.
class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      utf8.decode(File(key).readAsBytesSync());
}

void main() {
  late AdhkarRepository repo;

  setUpAll(() async => repo = await AdhkarRepository.load(_DiskBundle()));

  void expectFile(String path) {
    final f = File(path);
    expect(f.existsSync() && f.lengthSync() > 0, isTrue, reason: path);
  }

  test('groups are unique, used, and resolve', () {
    final ids = repo.groups.map((g) => g.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(repo.categories.map((c) => c.group).toSet(), ids.toSet());
  });

  test('categories and items are complete', () {
    expect(repo.categories.length, 132);
    expect(repo.categories.map((c) => c.id).toSet().length, 132);
    expect(repo.category(AdhkarRepository.morningEveningId), isNotNull);
    expect(repo.category(AdhkarRepository.sleepId), isNotNull);
    var total = 0;
    for (final c in repo.categories) {
      expect(c.title.trim(), isNotEmpty);
      expect(c.items, isNotEmpty);
      expect(c.items.map((i) => i.id).toSet().length, c.items.length,
          reason: 'category ${c.id}');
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
    expect(repo.reminders.length, inInclusiveRange(12, 16));
    expect(repo.reminders.map((r) => r.id).toSet().length,
        repo.reminders.length);
    for (final id in ['salawat', 'tasbih', 'istighfar']) {
      expect(repo.reminder(id), isNotNull);
    }
    expect(repo.reminders.first.id, 'salawat');
    for (final r in repo.reminders) {
      expect(r.prompt.trim(), isNotEmpty);
      expect(r.text.trim(), isNotEmpty);
      expect(r.audio, 'assets/audio/reminders/${r.id}.mp3');
      expectFile(r.audio);
    }
  });
}
