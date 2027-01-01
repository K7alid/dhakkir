import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/core/art/mihrab_layout.dart';
import 'package:dhakkir/core/art/sky.dart';
import 'package:dhakkir/core/art/sky_scene.dart';

export 'package:dhakkir/core/art/mihrab_layout.dart';

/// The home arch: stone, and the sky of this hour seen through it.
class MihrabPainter extends CustomPainter {
  MihrabPainter({
    required this.sky,
    required this.tokens,
    required this.dark,
    this.progress,
    this.beads = 0,
    this.moon = .5,
    this.pulse = 0,
    this.footing = 0,
  });

  final Sky sky;
  final Tokens tokens;
  final bool dark;

  /// How far the sun or moon is along its path; null hides it.
  final double? progress;

  /// Marks along the whole path, one per unit of time left.
  final int beads;
  final double moon;

  /// 0 or 1 at rest; in between, a wave of light runs through the stones.
  final double pulse;
  final double footing;

  @override
  void paint(Canvas canvas, Size size) {
    final l = MihrabLayout(size, footing: footing);
    final arch = l.arch;
    final light = progress == null
        ? Offset(arch.cx, arch.opening.center.dy)
        : l.body(progress!);
    _wall(canvas, l, light);
    _floor(canvas, l, light);
    _stones(canvas, l, light);
    canvas.save();
    canvas.clipPath(arch.outline());
    SkyScene(
      sky: sky,
      layout: l,
      light: light,
      progress: progress,
      beads: beads,
      moon: moon,
    ).paint(canvas);
    _depth(canvas, l);
    canvas.restore();
  }

  /// A breath of the same light on the wall around the opening.
  void _wall(Canvas canvas, MihrabLayout l, Offset light) {
    if (progress == null) return;
    final r = l.arch.a * 1.9;
    canvas.drawCircle(
      light,
      r,
      Paint()
        ..shader = ui.Gradient.radial(light, r, [
          sky.glow.withValues(alpha: dark ? .16 : .4),
          sky.glow.withValues(alpha: 0),
        ]),
    );
  }

  void _floor(Canvas canvas, MihrabLayout l, Offset light) {
    final o = l.arch.opening;
    final base = o.bottom + MihrabLayout.sill;
    if (footing > 0) {
      // Light leans away from whatever casts it.
      final lean = (l.arch.cx - light.dx) * .22;
      final p = Path()
        ..moveTo(o.left, base)
        ..lineTo(o.right, base)
        ..lineTo(o.right + footing * .34 + lean, base + footing)
        ..lineTo(o.left - footing * .34 + lean, base + footing)
        ..close();
      final on = progress == null ? .3 : 1.0;
      canvas.drawPath(
        p,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
          ..shader =
              ui.Gradient.linear(Offset(0, base), Offset(0, base + footing), [
                sky.glow.withValues(alpha: (dark ? .3 : .75) * on),
                sky.glow.withValues(alpha: 0),
              ]),
      );
    }
    final out = l.ring + MihrabLayout.reveal + 5;
    canvas.drawRRect(
      RRect.fromLTRBR(
        o.left - out,
        o.bottom,
        o.right + out,
        base,
        const Radius.circular(1.5),
      ),
      Paint()..color = Color.lerp(tokens.stoneAlt, sky.glow, dark ? .2 : .25)!,
    );
  }

  void _stones(Canvas canvas, MihrabLayout l, Offset light) {
    final arch = l.arch;
    final inner = MihrabLayout.reveal, outer = inner + l.ring;
    final reach = arch.a * 1.05;
    final strength = progress == null ? 0.0 : (dark ? .62 : .85);
    Color lit(Color tone, Offset at, [double extra = 0]) {
      final d = (at - light).distance / reach;
      final k = .04 + strength * math.exp(-d * d * 1.6) + extra;
      return Color.lerp(tone, sky.glow, k.clamp(0, .92))!;
    }

    final joint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = tokens.joint;

    // Voussoirs of two alternating stones, an odd number so one is the key.
    const n = 21;
    final s = arch.springU;
    for (var i = 0; i < n; i++) {
      final from = s + (1 - 2 * s) * i / n, to = s + (1 - 2 * s) * (i + 1) / n;
      var wave = 0.0;
      if (pulse > 0 && pulse < 1) {
        final v = ((i + .5) / n - .5).abs() * 2;
        wave =
            (1 - pulse) *
            math.exp(-math.pow((v - pulse * 1.25) / .16, 2).toDouble());
      }
      final tone = i.isEven ? tokens.stoneAlt : tokens.stone;
      final path = arch.stone(from, to, inner, outer);
      canvas.drawPath(
        path,
        Paint()..color = lit(tone, arch.at((from + to) / 2, inner), wave),
      );
      canvas.drawPath(path, joint);
    }

    // Each jamb is a single shaft between a capital and a base.
    final o = arch.opening;
    final cap = l.ring * .42;
    for (final side in const [1.0, -1.0]) {
      Rect block(double top, double bottom, double grow) {
        final x0 = arch.cx + side * (arch.a + inner - grow);
        final x1 = arch.cx + side * (arch.a + outer + grow);
        return Rect.fromLTRB(math.min(x0, x1), top, math.max(x0, x1), bottom);
      }

      final shaft = block(arch.spring, o.bottom, 0);
      canvas.drawRect(
        shaft,
        Paint()
          ..shader = ui.Gradient.linear(
            shaft.topCenter,
            shaft.bottomCenter,
            [
              for (var i = 0; i <= 6; i++)
                lit(
                  tokens.stone,
                  Offset(shaft.center.dx, shaft.top + shaft.height * i / 6),
                ),
            ],
            [for (var i = 0; i <= 6; i++) i / 6],
          ),
      );
      canvas.drawRect(shaft, joint);
      for (final r in [
        block(arch.spring, arch.spring + cap, 2.5),
        block(o.bottom - cap, o.bottom, 2.5),
      ]) {
        canvas.drawRect(r, Paint()..color = lit(tokens.stoneAlt, r.center));
        canvas.drawRect(r, joint);
      }
    }

    canvas.drawPath(
      arch.outline(inner),
      Paint()
        ..color = Color.lerp(
          tokens.stoneAlt,
          sky.colorAt(.7),
          dark ? .5 : .55,
        )!,
    );
  }

  void _depth(Canvas canvas, MihrabLayout l) {
    canvas.drawPath(
      l.arch.outline(3),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
        ..color = const Color(0xFF050A18).withValues(alpha: .42),
    );
  }

  @override
  bool shouldRepaint(MihrabPainter old) =>
      old.progress != progress ||
      old.sky.top != sky.top ||
      old.sky.bottom != sky.bottom ||
      old.pulse != pulse ||
      old.beads != beads ||
      old.footing != footing ||
      old.tokens != tokens;
}
