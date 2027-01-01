import 'package:dhakkir/features/adhkar/domain/adhkar.dart';

class AdhkarLibrary {
  const AdhkarLibrary({required this.groups, required this.categories});

  static const morningEveningId = 1;
  static const sleepId = 2;

  final List<AdhkarGroup> groups;
  final List<AdhkarCategory> categories;

  AdhkarCategory? category(int id) =>
      categories.where((c) => c.id == id).firstOrNull;

  List<AdhkarCategory> inGroup(String groupId) => [
    for (final c in categories)
      if (c.group == groupId) c,
  ];
}

abstract class AdhkarLibraryRepository {
  Future<AdhkarLibrary> load();
  Set<int> favorites();
  Future<void> saveFavorites(Set<int> categoryIds);
}
