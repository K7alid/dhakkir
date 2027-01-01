import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:dhakkir/core/art/sky.dart';
import 'package:dhakkir/core/theme/theme.dart';

/// Moments of one day at which [c] would fire, in minutes from midnight.
List<int> firesInDay(ReminderConfig c) {
  if (c.mode == ReminderMode.fixedTimes) return c.fixedTimes;
  final quiet = c.quietEnabled && c.quietStart != c.quietEnd;
  final from = quiet ? c.quietEnd : 0;
  final span = quiet ? (c.quietStart - c.quietEnd + 1440) % 1440 : 1440;
  return [for (var m = 0; m < span; m += c.intervalMinutes) (from + m) % 1440];
}

/// A day laid out from noon to noon under its own sky, so that the night sits
/// whole in the middle. Quiet hours sink; a mark stands for each reminder.
class DayRibbon extends StatefulWidget {
  const DayRibbon({super.key, required this.config, this.onQuiet});

  final ReminderConfig config;

  /// Called with the new window once a handle is let go; null shows no handles.
  final void Function(int start, int end)? onQuiet;

  @override
  State<DayRibbon> createState() => _DayRibbonState();
}

class _DayRibbonState extends State<DayRibbon> {
  static const _snap = 15;

  /// Quiet window while a handle is held.
  int? _start, _end;
  bool? _holdsStart;

  bool get _quiet =>
      widget.config.mode == ReminderMode.interval && widget.config.quietEnabled;

  ReminderConfig get _shown =>
      widget.config.copyWith(quietStart: _start, quietEnd: _end);

  static double xOf(int minute, double width) =>
      width * (1 - ((minute - 720 + 1440) % 1440) / 1440);

  int _minuteAt(double x, double width) {
    final m = (1 - (x / width).clamp(0, 1)) * 1440 + 720;
    return ((m / _snap).round() * _snap) % 1440;
  }

  void _grab(double x, double width) {
    final c = widget.config;
    final a = (x - xOf(c.quietStart, width)).abs();
    final b = (x - xOf(c.quietEnd, width)).abs();
    if (math.min(a, b) > 44) return;
    setState(() {
      _holdsStart = a <= b;
      _start = c.quietStart;
      _end = c.quietEnd;
    });
  }

  void _drag(double x, double width) {
    if (_holdsStart == null) return;
    final m = _minuteAt(x, width);
    if (m == (_holdsStart! ? _end : _start)) return;
    setState(() => _holdsStart! ? _start = m : _end = m);
  }

  void _drop() {
    if (_holdsStart == null) return;
    final s = _start!, e = _end!;
    setState(() => _holdsStart = _start = _end = null);
    if (s != widget.config.quietStart || e != widget.config.quietEnd) {
      widget.onQuiet?.call(s, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = _shown;
    final handles = _quiet && widget.onQuiet != null;
    return Semantics(
      label: _quiet
          ? 'اليوم: هدوء من ${arTime(c.quietStart)} إلى ${arTime(c.quietEnd)}'
          : 'اليوم: ${arDigits(firesInDay(c).length)} تذكيرات',
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragDown: handles
                ? (d) => _grab(d.localPosition.dx, w)
                : null,
            onHorizontalDragUpdate: handles
                ? (d) => _drag(d.localPosition.dx, w)
                : null,
            onHorizontalDragEnd: handles ? (_) => _drop() : null,
            onHorizontalDragCancel: handles ? _drop : null,
            child: Column(
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    size: Size(w, 84),
                    painter: _RibbonPainter(
                      config: c,
                      tokens: t,
                      handles: handles,
                      held: _holdsStart,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final s in const [
                        'الظهر',
                        '٦ م',
                        'منتصف الليل',
                        '٦ ص',
                        'الظهر',
                      ])
                        Text(
                          s,
                          textScaler: TextScaler.noScaling,
                          style: uiText(12, color: t.inkSoft),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter({
    required this.config,
    required this.tokens,
    required this.handles,
    required this.held,
  });

  final ReminderConfig config;
  final Tokens tokens;
  final bool handles;
  final bool? held;

  static const _head = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    final quiet = config.mode == ReminderMode.interval ? config.quiet : null;
    final band = Rect.fromLTRB(0, _head, size.width, size.height);
    final low = band.top + band.height * .74;
    final probe = DateTime(2000);
    bool hushed(double minute) =>
        quiet?.contains(probe.add(Duration(minutes: minute.round() % 1440))) ??
        false;

    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(band, const Radius.circular(10)));
    const step = 3.0;
    for (var x = 0.0; x < size.width; x += step) {
      final minute = ((1 - (x + step / 2) / size.width) * 1440 + 720) % 1440;
      final sky = Sky.soft(minute / 60);
      final down = hushed(minute);
      final r = Rect.fromLTRB(
        x,
        down ? low : band.top,
        x + step + .5,
        band.bottom,
      );
      Color calm(Color c) => down ? Color.lerp(c, tokens.ground, .35)! : c;
      canvas.drawRect(
        r,
        Paint()
          ..shader = ui.Gradient.linear(
            band.topCenter,
            band.bottomCenter,
            [calm(sky.top), calm(sky.middle), calm(sky.bottom)],
            const [0, .55, 1],
          ),
      );
    }
    _marks(canvas, band);
    canvas.restore();

    if (quiet == null || !handles) return;
    for (final (minute, on) in [
      (config.quietStart, held == true),
      (config.quietEnd, held == false),
    ]) {
      final x = _DayRibbonState.xOf(
        minute,
        size.width,
      ).clamp(9.0, size.width - 9);
      canvas.drawLine(
        Offset(x, 10),
        Offset(x, band.bottom),
        Paint()
          ..strokeWidth = 2
          ..color = tokens.ink,
      );
      canvas.drawCircle(
        Offset(x, 10),
        on ? 10 : 8.5,
        Paint()..color = tokens.ground,
      );
      canvas.drawCircle(
        Offset(x, 10),
        on ? 8.5 : 7,
        Paint()..color = tokens.ink,
      );
    }
  }

  void _marks(Canvas canvas, Rect band) {
    final fires = firesInDay(config);
    if (fires.isEmpty) return;
    final fixed = config.mode == ReminderMode.fixedTimes;
    // Closer than this the marks would fuse into a grey bar.
    final gap = fixed ? 99.0 : config.intervalMinutes / 1440 * band.width;
    final skip = math.max(1, (4.5 / gap).ceil());
    for (var i = 0; i < fires.length; i += skip) {
      final x = _DayRibbonState.xOf(fires[i], band.width);
      final sky = Sky.soft(fires[i] / 60);
      if (fixed) {
        canvas.drawLine(
          Offset(x, band.top + 10),
          Offset(x, band.bottom),
          Paint()
            ..strokeWidth = 2
            ..color = sky.text,
        );
        canvas.drawCircle(
          Offset(x, band.top + 12),
          5,
          Paint()..color = sky.text,
        );
      } else {
        canvas.drawLine(
          Offset(x, band.bottom - 15),
          Offset(x, band.bottom - 5),
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = gap > 12 ? 2 : 1.4
            ..color = Sky.onColor(sky.colorAt(.85)).withValues(alpha: .8),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter old) =>
      old.config != config || old.tokens != tokens || old.held != held;
}
