import 'package:flutter/material.dart';

/// Colours of `docs/DESIGN.md`, kept here so the popup process stays light.
class _Palette {
  const _Palette(
    this.surface,
    this.line,
    this.ink,
    this.inkSoft,
    this.primary,
    this.accent,
  );

  final Color surface, line, ink, inkSoft, primary, accent;

  static const light = _Palette(
    Color(0xFFFFFFFF),
    Color(0xFFD9DEDC),
    Color(0xFF14213A),
    Color(0xFF5A667B),
    Color(0xFF22437F),
    Color(0xFFB9602F),
  );
  static const dark = _Palette(
    Color(0xFF131E33),
    Color(0xFF22304B),
    Color(0xFFE9EDF5),
    Color(0xFF93A1BA),
    Color(0xFF9DB9EE),
    Color(0xFFE8A06A),
  );
}

ThemeData popupTheme(bool dark) {
  final p = dark ? _Palette.dark : _Palette.light;
  return ThemeData(
    brightness: dark ? Brightness.dark : Brightness.light,
    fontFamily: 'ReadexPro',
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: dark ? Brightness.dark : Brightness.light,
    ).copyWith(primary: p.primary, surface: p.surface, onSurface: p.ink),
  );
}

/// The reminder card: prompt, dhikr, two actions and a draining line.
class PopupCard extends StatelessWidget {
  const PopupCard({
    super.key,
    required this.prompt,
    required this.text,
    required this.dark,
    required this.life,
    required this.onClose,
    required this.onQuiet,
    required this.onOpen,
    this.radius = 20,
  });

  static const double width = 380;

  final String prompt;
  final String text;
  final bool dark;
  final double radius;

  /// 0 when the popup appears, 1 when it leaves.
  final Animation<double> life;
  final VoidCallback onClose;
  final VoidCallback onQuiet;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = dark ? _Palette.dark : _Palette.light;
    final shape = BorderRadius.circular(radius);
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: shape,
        border: Border.all(color: p.line),
        boxShadow: radius == 0
            ? null
            : const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 12,
                  offset: Offset(0, 3),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onOpen,
            canRequestFocus: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 10, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          prompt,
                          style: TextStyle(
                            fontFamily: 'ReadexPro',
                            // ReadexPro has no «ﷺ».
                            fontFamilyFallback: const ['Amiri'],
                            fontSize: 13,
                            color: p.primary,
                            fontVariations: const [FontVariation('wght', 500)],
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: onClose,
                        // No tooltip: it would not fit in a window this small.
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          semanticLabel: 'إغلاق',
                        ),
                        color: p.inkSoft,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ConstrainedBox(
                    // Very long adhkar scroll instead of leaving the screen.
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: SingleChildScrollView(
                      child: Text(
                        text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 24,
                          height: 1.9,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: onQuiet,
                      style: TextButton.styleFrom(
                        foregroundColor: p.inkSoft,
                        textStyle: const TextStyle(
                          fontFamily: 'ReadexPro',
                          fontSize: 13,
                        ),
                      ),
                      child: const Text('ساعة هدوء'),
                    ),
                  ),
                ),
                RepaintBoundary(
                  child: SizedBox(
                    height: 3,
                    child: AnimatedBuilder(
                      animation: life,
                      builder: (_, _) => FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: 1 - life.value,
                        child: ColoredBox(color: p.accent),
                      ),
                    ),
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
