import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/models/adhkar.dart';
import 'art/mihrab_painter.dart';
import 'art/sky.dart';
import 'clock.dart';
import 'theme.dart';

/// One reminder on its own, opened from its popup or notification.
class ReminderView extends StatelessWidget {
  const ReminderView(this.reminder, {super.key});

  final Reminder reminder;

  static const _footing = 56.0;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = AppScope.of(context);
    final now = uiNow();
    final sky = Sky.at(now);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final h = math.min(box.maxHeight, 760.0);
                    final size = Size(math.min(box.maxWidth, h * .74), h);
                    final l = MihrabLayout(size, footing: _footing);
                    final o = l.arch.opening;
                    return Center(
                      child: SizedBox.fromSize(
                        size: size,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: MihrabPainter(
                                    sky: sky,
                                    tokens: t,
                                    dark:
                                        Theme.of(context).brightness ==
                                        Brightness.dark,
                                    progress: .5,
                                    moon: moonPhase(now),
                                    footing: _footing,
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fromRect(
                              rect: Rect.fromLTRB(
                                o.left + 22,
                                l.body(.5).dy + l.arch.a * .2,
                                o.right - 22,
                                l.horizon - 8,
                              ),
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SizedBox(
                                    width: o.width - 44,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          reminder.prompt,
                                          textAlign: TextAlign.center,
                                          style: uiText(
                                            16,
                                            weight: 500,
                                            color: sky.text,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          reminder.text,
                                          textAlign: TextAlign.center,
                                          style: dhikrText(
                                            32 * c.textScale,
                                            color: sky.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: ValueListenableBuilder(
                  valueListenable: c.audio.playing,
                  builder: (context, playing, _) {
                    final on = playing == reminder.audio;
                    return Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => on
                                ? c.audio.stop()
                                : c.audio.play(
                                    reminder.audio,
                                    volume: c.config.volume,
                                  ),
                            icon: Icon(
                              on
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(on ? 'إيقاف' : 'استماع'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              if (on) c.audio.stop();
                              Navigator.of(context).maybePop();
                            },
                            child: const Text('إغلاق'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
