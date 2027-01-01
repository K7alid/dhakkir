import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/core/art/arch.dart';
import 'package:dhakkir/core/art/sky.dart';
import 'package:dhakkir/core/widgets/clock.dart';
import 'package:dhakkir/core/widgets/steady_digits.dart';
import 'package:dhakkir/core/theme/theme.dart';

/// The repetition counter: an arch with as many stones as there are
/// repetitions. Each tap lights one and lifts the sun a step.
class CounterArch extends StatefulWidget {
  const CounterArch({
    super.key,
    required this.total,
    required this.done,
    required this.onTap,
    this.size = const Size(208, 176),
  });

  final int total;
  final int done;
  final VoidCallback onTap;
  final Size size;

  @override
  State<CounterArch> createState() => _CounterArchState();
}

class _CounterArchState extends State<CounterArch> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final left = widget.total - widget.done;
    final sky = Sky.at(uiNow());
    final digit = widget.size.height * .33;
    return Semantics(
      button: true,
      label: left > 0
          ? 'عدّ. باقي ${arDigits(left)} من ${arDigits(widget.total)}'
          : 'اكتمل. التالي',
      excludeSemantics: true,
      onTap: widget.onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTap: () {
            setState(() => _down = false);
            widget.onTap();
          },
          child: AnimatedScale(
            scale: _down && !still ? .965 : 1,
            alignment: Alignment.bottomCenter,
            duration: const Duration(milliseconds: 90),
            child: TweenAnimationBuilder(
              tween: Tween(end: widget.done.toDouble()),
              duration: Duration(milliseconds: still ? 0 : 260),
              curve: Curves.easeOutCubic,
              builder: (context, done, child) => CustomPaint(
                size: widget.size,
                painter: CounterPainter(
                  total: widget.total,
                  done: done,
                  sky: sky,
                  tokens: t,
                ),
                child: child,
              ),
              child: SizedBox.fromSize(
                size: widget.size,
                child: Padding(
                  padding: EdgeInsets.only(
                    top: widget.size.height * .36,
                    bottom: 14,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        left > 0
                            ? SteadyDigits(
                                arDigits(left),
                                size: digit,
                                weight: 400,
                                color: sky.text,
                              )
                            : Text(
                                'تمّ',
                                style: uiText(
                                  digit * .7,
                                  weight: 500,
                                  color: sky.text,
                                  height: 1.7,
                                ),
                              ),
                        if (left > 0)
                          Text(
                            widget.total == 1
                                ? 'مرة واحدة'
                                : 'من ${arDigits(widget.total)}',
                            style: uiText(14, weight: 500, color: sky.text),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CounterPainter extends CustomPainter {
  const CounterPainter({
    required this.total,
    required this.done,
    required this.sky,
    required this.tokens,
  });

  final int total;
  final double done;
  final Sky sky;
  final Tokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = size.width * .088;
    const gap = 5.0;
    final side = ring + gap + 2;
    final arch = Arch(
      Rect.fromLTRB(
        side,
        (ring + gap) * 1.17 + 1,
        size.width - side,
        size.height - 3,
      ),
    );
    final o = arch.opening;

    canvas.save();
    canvas.clipPath(arch.outline());
    canvas.drawRect(
      o,
      Paint()
        ..shader = ui.Gradient.linear(
          o.topCenter,
          o.bottomCenter,
          // Stops short of the horizon, where the small print would fade.
          [sky.top, sky.middle, sky.colorAt(.78)],
          const [0, .7, 1],
        ),
    );
    final p = (done / total).clamp(0.0, 1.0);
    final inset = -arch.a * .2;
    // Half the journey: the last repetition puts the light under the keystone.
    final at = arch.at(.02 + .48 * p, inset);
    final r = arch.a * .09;
    final halo = arch.a * .95;
    canvas.drawCircle(
      at,
      halo,
      Paint()
        ..shader = ui.Gradient.radial(at, halo, [
          sky.glow.withValues(alpha: sky.sun ? .75 : .45),
          sky.glow.withValues(alpha: 0),
        ]),
    );
    canvas.drawCircle(at, r, Paint()..color = const Color(0xFFFFFBEF));
    canvas.restore();

    final joints = total <= 40;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = total <= 12 ? 2 : 1.2
      ..color = tokens.ground;
    for (var i = 0; i < total; i++) {
      final lit = (done - i).clamp(0.0, 1.0);
      final rest = i.isEven || total > 40 ? tokens.stoneAlt : tokens.stone;
      final base = total == 1 ? tokens.line : rest;
      final path = arch.stone(i / total, (i + 1) / total, gap, gap + ring);
      canvas.drawPath(
        path,
        Paint()..color = Color.lerp(base, tokens.accent, lit)!,
      );
      if (joints && total > 1) canvas.drawPath(path, line);
    }
    canvas.drawPath(
      arch.outline(gap + ring),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = tokens.joint,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
        0,
        size.height - math.max(3, size.height * .018),
        size.width,
        size.height,
        const Radius.circular(1.5),
      ),
      Paint()..color = tokens.joint,
    );
  }

  @override
  bool shouldRepaint(CounterPainter old) =>
      old.done != done ||
      old.total != total ||
      old.tokens != tokens ||
      old.sky.top != sky.top;
}
