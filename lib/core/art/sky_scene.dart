import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'package:dhakkir/core/art/mihrab_layout.dart';
import 'package:dhakkir/core/art/sky.dart';

/// Everything seen through the arch: sky, stars, the sun or moon on its way,
/// and the water it is heading for.
class SkyScene {
  const SkyScene({
    required this.sky,
    required this.layout,
    required this.light,
    required this.progress,
    required this.beads,
    required this.moon,
  });

  final Sky sky;
  final MihrabLayout layout;

  /// Where the sun or moon is.
  final Offset light;
  final double? progress;
  final int beads;
  final double moon;

  void paint(Canvas canvas) {
    _sky(canvas);
    if (progress != null) _body(canvas);
    _water(canvas);
    if (progress != null) _path(canvas);
  }

  static final List<(double, double, double)> _stars = () {
    final r = math.Random(28);
    return [
      for (var i = 0; i < 92; i++)
        (
          r.nextDouble(),
          math.pow(r.nextDouble(), 1.25).toDouble(),
          r.nextDouble(),
        ),
      // None behind the words, where a star would read as a dot on a letter.
    ].where((s) => (s.$1 - .5).abs() > .36 || s.$2 < .36 || s.$2 > .88).toList();
  }();

  static const _streaks = [
    (.16, .8, .5, .012),
    (.3, .835, .62, .016),
    (.84, .74, .44, .01),
    (.72, .9, .7, .014),
    (.1, .93, .46, .01),
    (.93, .48, .3, .01),
  ];

  static final List<double> _ripples = () {
    final r = math.Random(7);
    return [for (var i = 0; i < 16; i++) r.nextDouble()];
  }();

  void _sky(Canvas canvas) {
    final o = layout.arch.opening;
    final sea = layout.horizon;
    canvas.drawRect(
      o,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, o.top),
          Offset(0, sea),
          [sky.top, sky.middle, sky.bottom],
          const [0, .55, 1],
        ),
    );
    final stars = progress == null
        ? 0.0
        : ((sky.night - .2) / .8).clamp(0.0, 1.0);
    if (stars > 0) {
      for (final (x, y, m) in _stars) {
        final p = Offset(o.left + x * o.width, o.top + y * (sea - o.top) * .92);
        final fade = 1 - y * .7;
        canvas.drawCircle(
          p,
          m > .93 ? 1.5 : (m > .6 ? 1 : .65),
          Paint()
            ..color = const Color(
              0xFFFFFFFF,
            ).withValues(alpha: stars * fade * (.3 + .6 * m)),
        );
      }
    }
    if (progress == null) return;
    _clouds(canvas, o, sea);
    final halo = layout.arch.a * (sky.sun ? 1.15 : .8);
    final warm = sky.sun ? const Color(0xFFFFF3D6) : const Color(0xFFCFDCFA);
    canvas.drawCircle(
      light,
      halo,
      Paint()
        ..shader = ui.Gradient.radial(
          light,
          halo,
          [
            warm.withValues(alpha: sky.sun ? .8 : .34),
            warm.withValues(alpha: sky.sun ? .28 : .1),
            warm.withValues(alpha: 0),
          ],
          const [0, .3, 1],
        ),
    );
  }

  /// Thin streaks low in the sky, catching the light of the horizon.
  void _clouds(Canvas canvas, Rect o, double sea) {
    final h = sea - o.top;
    final paint = Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, o.width * .012);
    for (final (x, y, w, t) in _streaks) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(o.left + x * o.width, o.top + y * h),
          width: w * o.width,
          height: t * h,
        ),
        paint
          ..color = Color.lerp(
            sky.glow,
            const Color(0xFFFFFFFF),
            .25,
          )!.withValues(alpha: .34 * (1 - sky.night * .78)),
      );
    }
  }

  void _water(Canvas canvas) {
    final o = layout.arch.opening;
    final sea = layout.horizon;
    final depth = o.bottom - sea;
    final near = Color.lerp(sky.top, const Color(0xFF0A1428), .22)!;
    canvas.drawRect(
      Rect.fromLTRB(o.left, sea, o.right, o.bottom),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, sea), Offset(0, o.bottom), [
          Color.lerp(sky.bottom, near, .42)!,
          near,
        ]),
    );
    canvas.drawRect(
      Rect.fromLTRB(o.left, sea - .5, o.right, sea + .5),
      Paint()..color = sky.glow.withValues(alpha: .55),
    );
    if (progress == null) return;
    final high = ((sea - light.dy) / (sea - o.top)).clamp(0.0, 1.0);
    final n = _ripples.length;
    for (var i = 0; i < n; i++) {
      final f = (i + .6) / n;
      final y = sea + depth * math.pow(f, 1.25);
      final half = (3 + 20 * f + 12 * _ripples[i]) * (1 + high * .5);
      final x = light.dx + (_ripples[(i * 5 + 3) % n] - .5) * 14 * f;
      canvas.drawLine(
        Offset(x - half, y),
        Offset(x + half, y),
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = .9 + f * 1.3
          ..color = sky.glow.withValues(
            alpha: (sky.sun ? .9 : .6) * (1 - .55 * f) * (1 - .35 * high),
          ),
      );
    }
  }

  void _path(Canvas canvas) {
    final p = progress!;
    final mark = Paint()..color = sky.text.withValues(alpha: .55);
    for (var i = 1; i < beads; i++) {
      final f = i / beads;
      if (f < p + .03) continue;
      canvas.drawCircle(layout.body(f), beads > 40 ? .9 : 1.3, mark);
    }
    if (beads > 0 && p < .965) {
      canvas.drawCircle(
        layout.body(1),
        4.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = sky.text.withValues(alpha: .8),
      );
    }
  }

  /// Drawn before the water, so that it rises out of it and sinks into it.
  void _body(Canvas canvas) {
    final at = light;
    final r = layout.arch.a * .1;
    if (sky.sun) {
      canvas.drawCircle(at, r, Paint()..color = const Color(0xFFFFFBEF));
    } else {
      _moonDisc(canvas, at, r * 1.05);
    }
  }

  void _moonDisc(Canvas canvas, Offset at, double r) {
    canvas.drawCircle(
      at,
      r,
      Paint()..color = const Color(0xFFDFE8FF).withValues(alpha: .1),
    );
    // Never thinner than a visible crescent.
    final phase = moon < .5 ? moon.clamp(.07, .5) : moon.clamp(.5, .93);
    final k = math.cos(phase * 2 * math.pi);
    final side = phase < .5 ? 1.0 : -1.0;
    final box = Rect.fromCircle(center: at, radius: r);
    final lit = Path()..addArc(box, -math.pi / 2, side * math.pi);
    final bulge = Rect.fromCenter(
      center: at,
      width: 2 * r * k.abs(),
      height: 2 * r,
    );
    lit.arcTo(bulge, math.pi / 2, (k > 0 ? -side : side) * math.pi, false);
    canvas.drawPath(lit..close(), Paint()..color = const Color(0xFFF6F3E6));
  }
}
