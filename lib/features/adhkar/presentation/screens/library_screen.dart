import 'package:flutter/material.dart';

import 'package:dhakkir/features/adhkar/presentation/cubit/library_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/features/adhkar/domain/adhkar.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/category_tile.dart';
import 'package:dhakkir/features/adhkar/presentation/widgets/search_results.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  static const _all = '*', _starred = '+';

  final _query = TextEditingController();
  final _scroll = ScrollController();
  var _shelf = _all;

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _pick(String shelf) {
    setState(() => _shelf = shelf);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => box.maxWidth >= 740 ? _wide() : _narrow(),
  );

  /// Shelf id, its name and how many categories stand on it.
  List<(String, String, int)> _shelves(LibraryState c) => [
    (_all, 'الكل', c.library.categories.length),
    (_starred, 'المفضلة', c.favorites.length),
    for (final g in c.library.groups)
      (
        g.id,
        g.title,
        c.library.categories.where((k) => k.group == g.id).length,
      ),
  ];

  List<(String?, List<AdhkarCategory>)> _sections(LibraryState c) {
    final all = c.library.categories;
    return switch (_shelf) {
      _all => [
        for (final g in c.library.groups)
          (g.title, [...all.where((k) => k.group == g.id)]),
      ],
      _starred => [
        (null, [...all.where((k) => c.favorites.contains(k.id))]),
      ],
      _ => [
        (null, [...all.where((k) => k.group == _shelf)]),
      ],
    };
  }

  Widget _search() {
    final t = Tokens.of(context);
    OutlineInputBorder edge(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Insets.radius),
      borderSide: BorderSide(color: c, width: w),
    );
    return TextField(
      controller: _query,
      onChanged: context.read<LibraryCubit>().search,
      textInputAction: TextInputAction.search,
      style: uiText(16, color: t.ink),
      cursorColor: t.primary,
      decoration: InputDecoration(
        hintText: 'ابحث في الأبواب والأذكار',
        hintStyle: uiText(15, color: t.inkSoft),
        filled: true,
        fillColor: t.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        prefixIcon: Icon(Icons.search_rounded, color: t.inkSoft),
        suffixIcon: _query.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'مسح البحث',
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () {
                  _query.clear();
                  context.read<LibraryCubit>().search('');
                },
              ),
        enabledBorder: edge(t.line, 1),
        focusedBorder: edge(t.primary, 1.5),
      ),
    );
  }

  Widget _narrow() {
    final t = Tokens.of(context);
    final c = context.watch<LibraryCubit>().state;
    final searching = c.isSearching;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
            child: _search(),
          ),
          if (!searching)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  for (final (id, name, _) in _shelves(c))
                    _ShelfTab(
                      name: name,
                      selected: id == _shelf,
                      onTap: () => _pick(id),
                    ),
                ],
              ),
            ),
          Divider(color: t.line),
          Expanded(
            child: searching
                ? SearchResultsList(
                    c.results,
                    padding: const EdgeInsets.fromLTRB(16, 10, 8, 32),
                  )
                : _list(
                    c,
                    columns: 1,
                    padding: const EdgeInsets.fromLTRB(14, 4, 8, 32),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _wide() {
    final t = Tokens.of(context);
    final c = context.watch<LibraryCubit>().state;
    final searching = c.isSearching;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 264,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 12, bottom: 14),
                child: Text(
                  'الأذكار',
                  style: uiText(24, weight: 600, color: t.ink),
                ),
              ),
              for (final (id, name, n) in _shelves(c))
                ListTile(
                  selected: !searching && id == _shelf,
                  selectedTileColor: t.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Insets.radius),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  title: Text(
                    name,
                    style: uiText(
                      15,
                      weight: !searching && id == _shelf ? 600 : 400,
                      color: t.ink,
                    ),
                  ),
                  trailing: Text(
                    arDigits(n),
                    style: uiText(13, color: t.inkSoft),
                  ),
                  onTap: () {
                    _query.clear();
                    _pick(id);
                  },
                ),
            ],
          ),
        ),
        VerticalDivider(width: 1, color: t.line),
        Expanded(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 28, 32, 12),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: _search(),
                  ),
                ),
              ),
              Expanded(
                child: searching
                    ? SearchResultsList(
                        c.results,
                        padding: const EdgeInsets.fromLTRB(32, 4, 32, 32),
                      )
                    : LayoutBuilder(
                        builder: (context, box) => _list(
                          c,
                          columns: (box.maxWidth / 340).floor().clamp(1, 3),
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _list(
    LibraryState c, {
    required int columns,
    required EdgeInsets padding,
  }) {
    final t = Tokens.of(context);
    final sections = _sections(c);
    if (sections.every((s) => s.$2.isEmpty)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'علّم أي باب بالإشارة المجاورة له ليجتمع هنا ما تحب.',
            textAlign: TextAlign.center,
            style: uiText(15, color: t.inkSoft, height: 1.8),
          ),
        ),
      );
    }
    final grow = MediaQuery.textScalerOf(context).scale(10) / 10;
    return Scrollbar(
      controller: _scroll,
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverPadding(padding: EdgeInsets.only(top: padding.top)),
          for (final (title, items) in sections) ...[
            if (title != null)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  padding.left,
                  14,
                  padding.right + 8,
                  2,
                ),
                sliver: SliverToBoxAdapter(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: uiText(14, weight: 600, color: t.primary),
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.only(
                left: padding.left,
                right: padding.right,
              ),
              sliver: columns == 1
                  ? SliverList.builder(
                      itemCount: items.length,
                      itemBuilder: (_, i) => CategoryTile(items[i]),
                    )
                  : SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisExtent: 68 * grow,
                        crossAxisSpacing: 20,
                      ),
                      itemCount: items.length,
                      itemBuilder: (_, i) => CategoryTile(items[i]),
                    ),
            ),
          ],
          SliverPadding(padding: EdgeInsets.only(bottom: padding.bottom)),
        ],
      ),
    );
  }
}

class _ShelfTab extends StatelessWidget {
  const _ShelfTab({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 2.5,
                color: selected ? t.primary : t.primary.withValues(alpha: 0),
              ),
            ),
          ),
          child: Text(
            name,
            style: uiText(
              14.5,
              weight: selected ? 600 : 400,
              color: selected ? t.primary : t.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}
