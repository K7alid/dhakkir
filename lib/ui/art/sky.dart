import 'dart:math' as math;
import 'dart:ui';

/// The sky of an hour, as gradient stops plus what hangs in it.
class Sky {
  const Sky({
    required this.top,
    required this.middle,
    required this.bottom,
    required this.night,
    required this.sun,
  });

  final Color top;

  /// Keeps blue-to-orange skies from turning grey halfway down.
  final Color middle;
  final Color bottom;

  /// 0 in full daylight, 1 when stars are out.
  final double night;

  /// Sun when true, moon otherwise.
  final bool sun;

  static const _bands = <(double, Color, Color, Color, double)>[
    (0, Color(0xFF0A1230), Color(0xFF16264E), Color(0xFF27406F), 1),
    (4, Color(0xFF1B2A52), Color(0xFF6B5A86), Color(0xFFE2957A), .55),
    (6, Color(0xFF6FA3D8), Color(0xFFBCD0DF), Color(0xFFF3DDB8), 0),
    (11, Color(0xFF3F86CF), Color(0xFF82B8E4), Color(0xFFBFE0F2), 0),
    (15, Color(0xFF5C8FC0), Color(0xFFBBC9CF), Color(0xFFF2C27E), 0),
    (17.5, Color(0xFF3A2E5E), Color(0xFF8E4468), Color(0xFFE8744F), .25),
    (19, Color(0xFF0A1230), Color(0xFF16264E), Color(0xFF27406F), 1),
  ];

  /// Hours over which one band melts into the next, centred on the boundary.
  static const _blend = .9;

  /// To the minute, so that the picture only changes when the eye could tell.
  static Sky at(DateTime t) => atHour(t.hour + t.minute / 60);

  static Sky atHour(double h) {
    h %= 24;
    var i = _bands.lastIndexWhere((b) => h >= b.$1);
    var mix = 0.0;
    var next = i;
    final start = _bands[i].$1;
    final end = i + 1 < _bands.length ? _bands[i + 1].$1 : 24.0;
    if (end < 24 && h > end - _blend / 2) {
      next = i + 1;
      mix = (h - (end - _blend / 2)) / _blend;
    } else if (start > 0 && h < start + _blend / 2) {
      next = i;
      i = i - 1;
      mix = (h - (start - _blend / 2)) / _blend;
    }
    mix = mix * mix * (3 - 2 * mix);
    final a = _bands[i], b = _bands[next];
    return Sky(
      top: Color.lerp(a.$2, b.$2, mix)!,
      middle: Color.lerp(a.$3, b.$3, mix)!,
      bottom: Color.lerp(a.$4, b.$4, mix)!,
      night: a.$5 + (b.$5 - a.$5) * mix,
      sun: h >= 5.25 && h < 18.5,
    );
  }

  /// For a whole day seen at once: bands flow into each other without a
  /// plateau, since side by side the steps would show as edges.
  static Sky soft(double h) {
    h %= 24;
    const at = [1.5, 5.0, 8.5, 13.0, 16.25, 18.25, 20.5, 25.5];
    var i = at.lastIndexWhere((c) => h >= c);
    if (i < 0) {
      i = 6;
      h += 24;
    }
    final mix = (h - at[i]) / (at[i + 1] - at[i]);
    final a = _bands[i], b = _bands[(i + 1) % 7];
    return Sky(
      top: Color.lerp(a.$2, b.$2, mix)!,
      middle: Color.lerp(a.$3, b.$3, mix)!,
      bottom: Color.lerp(a.$4, b.$4, mix)!,
      night: a.$5 + (b.$5 - a.$5) * mix,
      sun: true,
    );
  }

  /// Colour at [f] of the way down.
  Color colorAt(double f) => f < .55
      ? Color.lerp(top, middle, f.clamp(0, .55) / .55)!
      : Color.lerp(middle, bottom, (f.clamp(.55, 1) - .55) / .45)!;

  /// Ink or near-white, whichever reads better over the middle of the sky.
  Color get text => onColor(colorAt(.5));

  static const _dark = Color(0xFF0E1930);
  static const _light = Color(0xFFF7F8FC);

  static Color onColor(Color bg) =>
      contrast(bg, _dark) >= contrast(bg, _light) ? _dark : _light;

  /// What the sky throws on the stone around it.
  Color get glow => sun
      ? Color.lerp(const Color(0xFFFFE2AE), bottom, .35)!
      : Color.lerp(const Color(0xFFAFC4EE), bottom, .25)!;

  /// The same sky with the life taken out of it, for when reminders are off.
  Sky get asleep {
    Color grey(Color c) {
      final l = (c.r * .3 + c.g * .59 + c.b * .11);
      return Color.lerp(
        c,
        Color.from(alpha: 1, red: l, green: l, blue: l + .03),
        .78,
      )!;
    }

    return Sky(
      top: grey(top),
      middle: grey(middle),
      bottom: grey(bottom),
      night: 0,
      sun: sun,
    );
  }
}

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

/// Age of the moon as a fraction of a lunation: 0 new, 0.5 full.
double moonPhase(DateTime t) {
  const synodic = 29.530588853;
  final days =
      t.toUtc().difference(DateTime.utc(2000, 1, 6, 18, 14)).inSeconds /
      Duration.secondsPerDay;
  return (days / synodic) % 1;
}
