import 'dart:math' as math;
import 'dart:ui';

import 'package:dhakkir/core/art/arch.dart';

/// Where things sit for a given canvas, shared by the painter and the widgets
/// laid over it.
class MihrabLayout {
  MihrabLayout(Size size, {this.footing = 0})
    : ring = (size.width * .078).clamp(14, 34).toDouble() {
    final side = ring + reveal + 6;
    // The offset keel climbs faster than the offset itself.
    arch = Arch(
      Rect.fromLTRB(
        side,
        (ring + reveal) * 1.17 + 2,
        size.width - side,
        size.height - footing - sill,
      ),
    );
  }

  static const reveal = 7.0;
  static const sill = 7.0;

  /// Space kept below the sill for the light that falls out of the arch.
  final double footing;
  final double ring;
  late final Arch arch;

  double get horizon {
    final o = arch.opening;
    return math.max(o.bottom - o.height * .17, arch.spring + 4);
  }

  double get pathInset => arch.a * .2;

  /// Parameter at which the sun's path leaves the horizon.
  double get rise {
    final o = arch.opening;
    return arch.onJamb((o.bottom - horizon) / arch.jamb);
  }

  Offset body(double progress) {
    final r = rise;
    return arch.at(r + (1 - 2 * r) * progress, -pathInset);
  }
}
