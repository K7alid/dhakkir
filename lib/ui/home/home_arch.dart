import 'package:flutter/material.dart';

import '../../core/app_controller.dart';
import '../../core/arabic.dart';
import '../../core/models/reminder_config.dart';
import '../../core/services/reminder_engine.dart';
import '../art/mihrab_painter.dart';
import '../art/sky.dart';
import '../clock.dart';
import '../theme.dart';
import 'journey.dart';

/// The arch with everything written in and under it. Repaints at most once a
/// second, and the sky itself only when the sun has visibly moved.
class HomeArch extends StatefulWidget {
  const HomeArch({super.key, required this.flash});

  /// Notifies when a wave of light should run through the stones.
  final Listenable flash;

  @override
  State<HomeArch> createState() => _HomeArchState();
}

class _HomeArchState extends State<HomeArch>
    with SingleTickerProviderStateMixin {
  static const _footing = 62.0;

  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  DateTime? _seen;

  @override
  void initState() {
    super.initState();
    widget.flash.addListener(_flash);
  }

  @override
  void dispose() {
    widget.flash.removeListener(_flash);
    _pulse.dispose();
    super.dispose();
  }

  void _flash() {
    if (mounted && !MediaQuery.disableAnimationsOf(context)) {
      _pulse.forward(from: 0);
    }
  }

  /// A later [next] than the one we were waiting for means it has just fired.
  void _watch(DateTime? next, DateTime now) {
    final seen = _seen;
    _seen = next;
    if (seen != null &&
        next != null &&
        next.isAfter(seen) &&
        now.difference(seen).inSeconds.abs() < 5) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _flash());
    }
  }

  bool _counting(AppController c, EngineStatus s) =>
      c.config.enabled &&
      s.nextFire != null &&
      !(s.pausedUntil?.isAfter(uiNow()) ?? false);

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    return ValueListenableBuilder(
      valueListenable: c.engine.status,
      builder: (context, status, _) => Beat(
        // Only a running countdown needs every second.
        every: Duration(seconds: _counting(c, status) ? 1 : 20),
        builder: (context, now) {
          _watch(status.nextFire, now);
          return _picture(context, c, status, now);
        },
      ),
    );
  }

  Widget _picture(
    BuildContext context,
    AppController c,
    EngineStatus status,
    DateTime now,
  ) {
    final t = Tokens.of(context);
    final config = c.config;
    final paused =
        config.enabled && (status.pausedUntil?.isAfter(now) ?? false);
    final next = config.enabled ? status.nextFire : null;
    final awake = next != null || paused;

    double? progress;
    var beads = 0;
    if (paused) {
      progress = 0;
      beads = 24;
    } else if (next != null) {
      final start = journeyStart(config, next, now);
      progress = (journeyProgress(start, next, now) * 900).round() / 900;
      beads = journeyBeads(start, next);
    }
    final real = Sky.at(now);
    final sky = awake ? real : real.asleep;

    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final l = MihrabLayout(size, footing: _footing);
        final o = l.arch.opening;
        final side = l.pathInset + 14;
        return Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) => CustomPaint(
                    painter: MihrabPainter(
                      sky: sky,
                      tokens: t,
                      dark: Theme.of(context).brightness == Brightness.dark,
                      progress: progress,
                      beads: beads,
                      moon: moonPhase(now),
                      pulse: _pulse.value,
                      footing: _footing,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: Rect.fromLTRB(
                o.left + side,
                o.top + o.height * .24,
                o.right - side,
                l.horizon - 10,
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _words(
                    config.enabled,
                    paused,
                    status,
                    now,
                    sky.text,
                    size.width,
                    config.reminderIds.isEmpty,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 0,
              height: _footing - 10,
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        config.mode == ReminderMode.interval &&
                                !paused &&
                                next != null &&
                                (config.quiet?.contains(now) ?? false)
                            ? 'هدوء حتى'
                            : scheduleSummary(config),
                        style: uiText(15, color: t.inkSoft),
                      ),
                    ),
                  ),
                  if (next != null && !paused)
                    Text(
                      arTime(minutesOfDay(next)),
                      semanticsLabel:
                          'التذكير القادم الساعة ${arTime(minutesOfDay(next))}',
                      style: uiText(20, weight: 600, color: t.accent),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _words(
    bool enabled,
    bool paused,
    EngineStatus status,
    DateTime now,
    Color ink,
    double width,
    bool none,
  ) {
    final big = (width * .17).clamp(44, 84).toDouble();
    Widget lines(String small, Widget main) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(small, style: uiText(15, weight: 500, color: ink)),
        const SizedBox(height: 2),
        main,
      ],
    );
    Widget word(String s) =>
        Text(s, style: uiText(big * .5, weight: 500, color: ink, height: 1.5));

    if (!enabled) return lines('التذكير', word('متوقف'));
    if (paused) {
      return lines('صامت حتى', word(arTime(minutesOfDay(status.pausedUntil!))));
    }
    final next = status.nextFire;
    if (next == null) {
      return none
          ? lines('لم تختر بعد', word('أي ذكر'))
          : lines('لا موعد', word('بعد'));
    }
    final left = next.difference(now);
    final text = countdown(left);
    return Semantics(
      label: 'التذكير القادم بعد ${countdownSpoken(left)}',
      excludeSemantics: true,
      child: lines(
        'التذكير القادم بعد',
        SteadyDigits(text, size: text.length > 5 ? big * .76 : big, color: ink),
      ),
    );
  }
}

/// Digits in equal cells, so a running clock does not shiver.
class SteadyDigits extends StatelessWidget {
  const SteadyDigits(
    this.text, {
    super.key,
    required this.size,
    required this.color,
    this.weight = 300,
  });

  final String text;
  final double size;
  final double weight;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = uiText(size, weight: weight, color: color, height: 1.25);
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        for (final ch in text.characters)
          SizedBox(
            width: size * (ch == ':' ? .28 : .55),
            child: Text(
              ch,
              textAlign: TextAlign.center,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.noScaling,
              style: style,
            ),
          ),
      ],
    );
  }
}
