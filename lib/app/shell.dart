import 'package:flutter/material.dart';

import 'package:dhakkir/core/art/glyphs.dart';
import 'package:dhakkir/features/home/presentation/screens/home_screen.dart';
import 'package:dhakkir/features/adhkar/presentation/screens/library_screen.dart';
import 'package:dhakkir/features/reminders/presentation/screens/reminders_screen.dart';
import 'package:dhakkir/features/settings/presentation/screens/settings_screen.dart';
import 'package:dhakkir/core/theme/theme.dart';

/// The four places of the app, behind a bottom bar or a side rail.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  static const _places = [
    (Glyph.home, 'الرئيسية'),
    (Glyph.book, 'الأذكار'),
    (Glyph.bell, 'التذكير'),
    (Glyph.settings, 'الإعدادات'),
  ];

  var _at = 0;
  final _seen = {0};

  void _go(int i) => setState(() {
    _at = i;
    _seen.add(i);
  });

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final wide = MediaQuery.sizeOf(context).width >= Insets.wide;
    final screens = [
      HomeScreen(onEditReminders: () => _go(2)),
      const LibraryScreen(),
      const RemindersScreen(),
      const SettingsScreen(),
    ];
    final body = IndexedStack(
      index: _at,
      sizing: StackFit.expand,
      children: [
        for (final (i, s) in screens.indexed)
          // Hidden tabs keep their state but none of their timers.
          TickerMode(
            enabled: i == _at,
            child: _seen.contains(i) ? s : const SizedBox.shrink(),
          ),
      ],
    );
    final items = [
      for (final (i, (glyph, name)) in _places.indexed)
        _NavItem(
          glyph: glyph,
          name: name,
          selected: i == _at,
          onTap: () => _go(i),
          wide: wide,
        ),
    ];
    return PopScope(
      canPop: _at == 0,
      onPopInvokedWithResult: (did, _) {
        if (!did) _go(0);
      },
      child: Scaffold(
        body: wide
            ? Row(
                // The rail comes last so that the arch's light on the wall
                // stays beneath it.
                textDirection: TextDirection.ltr,
                children: [
                  Expanded(child: body),
                  Container(
                    width: 112,
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: t.line)),
                    ),
                    child: SafeArea(
                      child: Column(
                        children: [
                          const SizedBox(height: 18),
                          ExcludeSemantics(
                            child: Text(
                              'ذَكِّر',
                              style: dhikrText(32, color: t.ink, height: 1.8),
                            ),
                          ),
                          const SizedBox(height: 18),
                          ...items,
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : body,
        bottomNavigationBar: wide
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: t.surface,
                  border: Border(top: BorderSide(color: t.line)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [for (final i in items) Expanded(child: i)],
                  ),
                ),
              ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.glyph,
    required this.name,
    required this.selected,
    required this.onTap,
    required this.wide,
  });

  final Glyph glyph;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final color = selected ? t.primary : t.inkSoft;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: wide ? 80 : 64,
            width: wide ? double.infinity : null,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GlyphIcon(
                  glyph,
                  color: color,
                  active: selected,
                  size: wide ? 28 : 25,
                ),
                const SizedBox(height: 4),
                Text(
                  name,
                  maxLines: 1,
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.2),
                  style: uiText(
                    wide ? 13 : 12,
                    weight: selected ? 600 : 400,
                    color: color,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
