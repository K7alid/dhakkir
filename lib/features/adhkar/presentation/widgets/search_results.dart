import 'package:flutter/material.dart';

import 'package:dhakkir/features/adhkar/presentation/screens/reader_screen.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/category_tile.dart';
import 'package:dhakkir/features/adhkar/domain/search_adhkar.dart';

class SearchResultsList extends StatelessWidget {
  const SearchResultsList(this.results, {super.key, required this.padding});

  final SearchResults results;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'لا نتائج. جرّب كلمة أقصر أو مرادفًا لها.',
          textAlign: TextAlign.center,
          style: uiText(15, color: t.inkSoft),
        ),
      );
    }
    final cats = results.categories, hits = results.adhkar;
    Widget head(String s) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 6, 4),
      child: Semantics(
        header: true,
        child: Text(s, style: uiText(14, weight: 600, color: t.primary)),
      ),
    );
    final rows = <Widget Function()>[
      if (cats.isNotEmpty) () => head('الأبواب'),
      for (final c in cats) () => CategoryTile(c),
      if (hits.isNotEmpty) () => head('في نص الأذكار'),
      for (final h in hits) () => _HitRow(h),
    ];
    return ListView.builder(
      padding: padding,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: rows.length,
      itemBuilder: (_, i) => rows[i](),
    );
  }
}

class _HitRow extends StatelessWidget {
  const _HitRow(this.hit);

  final DhikrHit hit;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(Insets.radius),
      onTap: () => openReader(context, hit.category, start: hit.index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: hit.before),
                  TextSpan(
                    text: hit.match,
                    style: TextStyle(
                      color: t.primary,
                      backgroundColor: t.primary.withValues(alpha: .14),
                    ),
                  ),
                  TextSpan(text: hit.after),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: dhikrText(19, color: t.ink),
            ),
            Text(hit.category.title, style: uiText(13, color: t.inkSoft)),
          ],
        ),
      ),
    );
  }
}
