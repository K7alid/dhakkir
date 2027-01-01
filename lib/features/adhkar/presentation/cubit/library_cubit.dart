import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:dhakkir/features/adhkar/domain/adhkar.dart';
import 'package:dhakkir/features/adhkar/domain/adhkar_library.dart';
import 'package:dhakkir/features/adhkar/domain/search_adhkar.dart';

@immutable
class LibraryState {
  const LibraryState({
    this.library = const AdhkarLibrary(groups: [], categories: []),
    this.favorites = const {},
    this.query = '',
    this.results = const SearchResults([], []),
  });

  final AdhkarLibrary library;
  final Set<int> favorites;
  final String query;
  final SearchResults results;

  bool get isSearching => query.trim().isNotEmpty;

  List<AdhkarCategory> get favoriteCategories => [
    for (final c in library.categories)
      if (favorites.contains(c.id)) c,
  ];

  LibraryState copyWith({
    Set<int>? favorites,
    String? query,
    SearchResults? results,
  }) => LibraryState(
    library: library,
    favorites: favorites ?? this.favorites,
    query: query ?? this.query,
    results: results ?? this.results,
  );
}

class LibraryCubit extends Cubit<LibraryState> {
  LibraryCubit(this._repository) : super(const LibraryState());

  final AdhkarLibraryRepository _repository;

  /// Built on the first search: folding the whole book takes a moment.
  late final _index = SearchIndex(state.library.categories);

  Future<void> load() async => emit(
    LibraryState(
      library: await _repository.load(),
      favorites: _repository.favorites(),
    ),
  );

  void search(String query) => emit(
    state.copyWith(
      query: query,
      results: query.trim().isEmpty
          ? const SearchResults([], [])
          : _index.find(query),
    ),
  );

  Future<void> toggleFavorite(int categoryId) async {
    final next = {...state.favorites};
    if (!next.remove(categoryId)) next.add(categoryId);
    emit(state.copyWith(favorites: next));
    await _repository.saveFavorites(next);
  }
}
