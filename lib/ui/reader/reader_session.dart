import 'package:flutter/foundation.dart';

import '../../core/models/adhkar.dart';

/// Counting state of one sitting with a category.
class ReaderSession extends ChangeNotifier {
  ReaderSession(this.category, {int start = 0})
    : _done = List.filled(category.items.length, 0),
      _index = start.clamp(0, category.items.length - 1);

  final AdhkarCategory category;
  final List<int> _done;

  /// Equal to the number of items on the closing page.
  int get index => _index;
  int _index;

  int get length => category.items.length;
  bool get atEnd => _index >= length;

  int done(int i) => _done[i];
  bool isComplete(int i) => _done[i] >= category.items[i].count;
  int get completed =>
      [for (var i = 0; i < length; i++) i].where(isComplete).length;
  int get firstUnfinished =>
      [for (var i = 0; i < length; i++) i].indexWhere((i) => !isComplete(i));

  void goTo(int i) {
    final to = i.clamp(0, length);
    if (to == _index) return;
    _index = to;
    notifyListeners();
  }

  /// Counts one repetition of the current dhikr. True when that was the last.
  bool count() {
    if (atEnd || isComplete(_index)) return false;
    _done[_index]++;
    notifyListeners();
    return isComplete(_index);
  }

  void restart() {
    _done.fillRange(0, length, 0);
    _index = 0;
    notifyListeners();
  }
}
