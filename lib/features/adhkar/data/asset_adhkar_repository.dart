import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dhakkir/features/adhkar/domain/adhkar.dart';
import 'package:dhakkir/features/adhkar/domain/adhkar_library.dart';

class AssetAdhkarRepository implements AdhkarLibraryRepository {
  AssetAdhkarRepository(this._bundle, this._prefs);

  static const _key = 'favorites';

  final AssetBundle _bundle;
  final SharedPreferences _prefs;

  @override
  Future<AdhkarLibrary> load() async {
    final json =
        jsonDecode(await _bundle.loadString('assets/data/adhkar.json')) as Map;
    List<T> list<T>(Object? v, T Function(Map<String, Object?>) parse) => [
      for (final e in v as List) parse((e as Map).cast<String, Object?>()),
    ];
    return AdhkarLibrary(
      groups: list(json['groups'], AdhkarGroup.fromJson),
      categories: list(json['categories'], AdhkarCategory.fromJson),
    );
  }

  @override
  Set<int> favorites() => {
    for (final s in _prefs.getStringList(_key) ?? const []) int.parse(s),
  };

  @override
  Future<void> saveFavorites(Set<int> ids) =>
      _prefs.setStringList(_key, [for (final id in ids) '$id']);
}
