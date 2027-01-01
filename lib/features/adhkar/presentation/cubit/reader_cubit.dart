import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:dhakkir/features/adhkar/domain/adhkar.dart';

/// One sitting with a category: where the reader is and what was counted.
@immutable
class ReaderState {
  const ReaderState(this.category, this.index, this._done);

  final AdhkarCategory category;

  /// Equal to the number of items on the closing page.
  final int index;
  final List<int> _done;

  int get length => category.items.length;
  bool get atEnd => index >= length;

  int done(int i) => _done[i];
  bool isComplete(int i) => _done[i] >= category.items[i].count;
  int get completed =>
      [for (var i = 0; i < length; i++) i].where(isComplete).length;
  int get firstUnfinished =>
      [for (var i = 0; i < length; i++) i].indexWhere((i) => !isComplete(i));
}

class ReaderCubit extends Cubit<ReaderState> {
  ReaderCubit(AdhkarCategory category, {int start = 0})
    : super(
        ReaderState(
          category,
          start.clamp(0, category.items.length - 1),
          List.filled(category.items.length, 0),
        ),
      );

  void goTo(int i) {
    final to = i.clamp(0, state.length);
    if (to != state.index) emit(ReaderState(state.category, to, state._done));
  }

  /// Counts one repetition of the current dhikr. True when that was the last.
  bool count() {
    final at = state.index;
    if (state.atEnd || state.isComplete(at)) return false;
    final done = [...state._done]..[at] += 1;
    emit(ReaderState(state.category, at, done));
    return state.isComplete(at);
  }

  void restart() =>
      emit(ReaderState(state.category, 0, List.filled(state.length, 0)));
}
