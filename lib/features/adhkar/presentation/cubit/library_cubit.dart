import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/adhkar.dart';
import '../../domain/adhkar_library.dart';

@immutable
class LibraryState {
  const LibraryState({
    this.library = const AdhkarLibrary(groups: [], categories: []),
    this.favorites = const {},
  });

  final AdhkarLibrary library;
  final Set<int> favorites;

  List<AdhkarCategory> get favoriteCategories =>
      [for (final c in library.categories) if (favorites.contains(c.id)) c];
}

class LibraryCubit extends Cubit<LibraryState> {
  LibraryCubit(this._repository) : super(const LibraryState());

  final AdhkarLibraryRepository _repository;

  Future<void> load() async => emit(LibraryState(
        library: await _repository.load(),
        favorites: _repository.favorites(),
      ));

  Future<void> toggleFavorite(int categoryId) async {
    final next = {...state.favorites};
    if (!next.remove(categoryId)) next.add(categoryId);
    emit(LibraryState(library: state.library, favorites: next));
    await _repository.saveFavorites(next);
  }
}
