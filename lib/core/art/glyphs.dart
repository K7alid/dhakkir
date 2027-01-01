import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'package:dhakkir/core/art/arch.dart';

enum Glyph { home, book, bell, settings }

/// The four navigation marks, drawn so that they share one stroke and the
/// first of them is the arch itself.
class GlyphIcon extends StatelessWidget {
  const GlyphIcon(
    this.glyph, {
    super.key,
    required this.color,
    this.active = false,
    this.size = 26,
  });

  final Glyph glyph;
  final Color color;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(glyph, color, active),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color, this.active);

  final Glyph glyph;
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    void shape(Path p, {Path? hole}) {
      if (!active) {
        canvas.drawPath(p, line);
        if (hole != null) canvas.drawPath(hole, fill);
        return;
      }
      final solid = hole == null
          ? p
          : Path.combine(PathOperation.difference, p, hole);
      canvas.drawPath(solid, fill);
      if (hole == null) canvas.drawPath(p, line);
    }

    switch (glyph) {
      case Glyph.home:
        shape(
          Arch(const Rect.fromLTRB(4.5, 2.8, 19.5, 21)).outline(),
          hole: Path()
            ..addOval(
              Rect.fromCircle(
                center: const Offset(12, 13),
                radius: active ? 2.8 : 2.1,
              ),
            ),
        );
      case Glyph.book:
        final page = Path()
          ..moveTo(12, 6.6)
          ..cubicTo(9.8, 4.9, 6.6, 4.4, 3.4, 4.7)
          ..lineTo(3.4, 17.9)
          ..cubicTo(6.6, 17.6, 9.8, 18.1, 12, 19.8)
          ..close();
        final mirror = Matrix4.diagonal3Values(-1, 1, 1)
          ..setTranslationRaw(24, 0, 0);
        shape(page);
        canvas.drawPath(page.transform(mirror.storage), line);
      case Glyph.bell:
        shape(
          Path()
            ..moveTo(4.4, 17)
            ..cubicTo(6.2, 15.2, 6.4, 13, 6.4, 10)
            ..cubicTo(6.4, 6.4, 8.8, 4, 12, 4)
            ..cubicTo(15.2, 4, 17.6, 6.4, 17.6, 10)
            ..cubicTo(17.6, 13, 17.8, 15.2, 19.6, 17)
            ..close(),
        );
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(12, 18.4), radius: 2.4),
          math.pi * .12,
          math.pi * .76,
          false,
          line,
        );
      case Glyph.settings:
        for (final (y, x) in const [(7.5, 15.5), (16.5, 8.5)]) {
          canvas.drawLine(Offset(3.6, y), Offset(x - 2.7, y), line);
          canvas.drawLine(Offset(x + 2.7, y), Offset(20.4, y), line);
          canvas.drawCircle(Offset(x, y), 2.7, active ? fill : line);
        }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.color != color || old.active != active || old.glyph != glyph;
}
