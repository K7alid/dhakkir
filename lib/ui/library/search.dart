import '../../core/arabic.dart';
import '../../core/data/adhkar_repository.dart';
import '../../core/models/adhkar.dart';

/// Text with its tashkeel-free twin and the way back from one to the other.
class Folded {
  Folded(this.text) {
    final out = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      final n = _memo[text[i]] ??= arNormalize(text[i]).toLowerCase();
      for (var k = 0; k < n.length; k++) {
        _at.add(i);
      }
      out.write(n);
    }
    plain = out.toString();
  }

  /// The whole book uses a few dozen letters; fold each of them once.
  static final _memo = <String, String>{};

  final String text;
  late final String plain;
  final _at = <int>[];

  /// `[start, end)` in [text] for a match of [length] at [i] in [plain],
  /// stretched over the marks that belong to its last letter.
  (int, int) origin(int i, int length) =>
      (_at[i], i + length < _at.length ? _at[i + length] : text.length);
}

class DhikrHit {
  const DhikrHit(
    this.category,
    this.index,
    this.before,
    this.match,
    this.after,
  );

  final AdhkarCategory category;
  final int index;
  final String before;
  final String match;
  final String after;
}

class SearchResults {
  const SearchResults(this.categories, this.adhkar);

  final List<AdhkarCategory> categories;
  final List<DhikrHit> adhkar;

  bool get isEmpty => categories.isEmpty && adhkar.isEmpty;
}

class SearchIndex {
  SearchIndex(AdhkarRepository repo)
    : _entries = [
        for (final c in repo.categories)
          (c, Folded(c.title), [for (final d in c.items) Folded(d.text)]),
      ];

  final List<(AdhkarCategory, Folded, List<Folded>)> _entries;

  static const _limit = 60;

  /// Every word of [query] must appear; tashkeel and letter variants are
  /// ignored on both sides.
  SearchResults find(String query) {
    final whole = arNormalize(query).toLowerCase().trim();
    final words = whole
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return const SearchResults([], []);
    bool has(Folded f) => words.every(f.plain.contains);
    final titles = <AdhkarCategory>[];
    final hits = <DhikrHit>[];
    for (final (c, title, items) in _entries) {
      if (has(title)) titles.add(c);
      for (var i = 0; i < items.length && hits.length < _limit; i++) {
        if (has(items[i])) hits.add(_hit(c, i, items[i], whole, words.first));
      }
    }
    return SearchResults(titles, hits);
  }

  DhikrHit _hit(
    AdhkarCategory c,
    int index,
    Folded f,
    String whole,
    String word,
  ) {
    var key = whole;
    var at = f.plain.indexOf(key);
    if (at < 0) at = f.plain.indexOf(key = word);
    final (start, end) = f.origin(at, key.length);
    var from = 0;
    if (start > 48) {
      from = f.text.indexOf(' ', start - 40) + 1;
      if (from > start) from = start;
    }
    return DhikrHit(
      c,
      index,
      '${from > 0 ? '… ' : ''}${f.text.substring(from, start)}',
      f.text.substring(start, end),
      f.text.substring(end, (end + 110).clamp(0, f.text.length)),
    );
  }
}
