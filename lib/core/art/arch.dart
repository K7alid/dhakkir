import 'dart:math' as math;
import 'dart:ui';

/// The keel arch of Fatimid Cairo: a round haunch that straightens into two
/// lines meeting at a point, standing on straight jambs.
///
/// Every offset of it is parallel, so one parameter `u` (0 at the right foot,
/// .5 at the apex, 1 at the left foot) addresses the opening, the stone ring
/// outside it and the sun's path inside it alike.
class Arch {
  Arch(this.opening) : a = opening.width / 2, cx = opening.center.dx {
    spring = opening.top + _rise(0);
  }

  /// Arch whose curve alone fills [width], with no jambs.
  factory Arch.crown(Offset center, double width) {
    final a = width / 2;
    return Arch(
      Rect.fromLTRB(
        center.dx - a,
        center.dy - a * riseRatio,
        center.dx + a,
        center.dy,
      ),
    );
  }

  /// Bounds of the clear opening.
  final Rect opening;
  final double a;
  final double cx;

  /// y of the springing line, where jambs become arch.
  late final double spring;

  static const _turn = 59 * math.pi / 180;
  static const _round = .88;
  static final _cos = math.cos(_turn);
  static final _sin = math.sin(_turn);

  /// Height of the curve over its half-span.
  static final riseRatio =
      _round * _sin + (1 - _round + _round * _cos) * _cos / _sin;

  double _radius(double d) => a * _round + d;

  /// Half-width where the haunch ends and the straight keel begins.
  double _shoulder(double d) => a * (1 - _round) + _radius(d) * _cos;

  double _keel(double d) => _shoulder(d) / _sin;

  double _rise(double d) => _radius(d) * _sin + _keel(d) * _cos;

  double get jamb => math.max(0, opening.bottom - spring);

  /// Length of half the curve, springing to apex.
  late final double _half = _radius(0) * _turn + _keel(0);

  double get length => 2 * (jamb + _half);

  /// `u` at the springing line on the right; the left one is `1 - springU`.
  late final double springU = jamb / length;

  /// The `u` of a point [f] of the way up the right jamb.
  double onJamb(double f) => springU * f.clamp(0, 1);

  /// Apex height of the curve offset by [d] (outward positive).
  double apexY(double d) => spring - _rise(d);

  Offset at(double u, [double d = 0]) {
    final v = u <= .5 ? u : 1 - u;
    final side = u <= .5 ? 1.0 : -1.0;
    if (v < springU) {
      return Offset(cx + side * (a + d), opening.bottom - jamb * v / springU);
    }
    final f = (v - springU) / (.5 - springU);
    // The split is taken on the opening, so joints fan out with the offset.
    final split = _radius(0) * _turn / _half;
    final r = _radius(d);
    if (f <= split) {
      final ang = _turn * f / split;
      return Offset(
        cx + side * (a * (1 - _round) + r * math.cos(ang)),
        spring - r * math.sin(ang),
      );
    }
    final k = _keel(d) * (f - split) / (1 - split);
    return Offset(
      cx + side * (_shoulder(d) - k * _sin),
      spring - r * _sin - k * _cos,
    );
  }

  /// Closed outline of the arch offset by [d].
  Path outline([double d = 0]) {
    final r = Radius.circular(_radius(d));
    final y = spring - _radius(d) * _sin;
    return Path()
      ..moveTo(cx + a + d, opening.bottom)
      ..lineTo(cx + a + d, spring)
      ..arcToPoint(Offset(cx + _shoulder(d), y), radius: r, clockwise: false)
      ..lineTo(cx, apexY(d))
      ..lineTo(cx - _shoulder(d), y)
      ..arcToPoint(Offset(cx - a - d, spring), radius: r, clockwise: false)
      ..lineTo(cx - a - d, opening.bottom)
      ..close();
  }

  /// One stone of the ring, between offsets [inner] and [outer].
  Path stone(double from, double to, double inner, double outer) {
    final n = math.max(2, ((to - from) * length / 5).ceil());
    // Sampling must hit the apex exactly or the keystone loses its point.
    final us = <double>[
      for (var i = 0; i <= n; i++) from + (to - from) * i / n,
      if (from < .5 && to > .5) .5,
    ]..sort();
    return Path()..addPolygon([
      for (final u in us) at(u, inner),
      for (final u in us.reversed) at(u, outer),
    ], true);
  }
}
