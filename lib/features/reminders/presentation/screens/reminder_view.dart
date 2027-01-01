import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:dhakkir/core/audio/audio_cubit.dart';
import 'package:dhakkir/core/settings/settings_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:dhakkir/core/art/mihrab_painter.dart';
import 'package:dhakkir/core/art/sky.dart';
import 'package:dhakkir/core/widgets/clock.dart';
import 'package:dhakkir/core/theme/theme.dart';

/// One reminder on its own, opened from its popup or notification.
class ReminderView extends StatelessWidget {
  const ReminderView(this.reminder, {super.key});

  final Reminder reminder;

  static const _footing = 56.0;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final scale = context.select((SettingsCubit c) => c.state.textScale);
    final audio = context.watch<AudioCubit>();
    final on = audio.state == reminder.audio;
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
                                            32 * scale,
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
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => audio.toggle(reminder.audio),
                        icon: Icon(
                          on ? Icons.stop_rounded : Icons.play_arrow_rounded,
                        ),
                        label: Text(on ? 'إيقاف' : 'استماع'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          if (on) audio.stop();
                          Navigator.of(context).maybePop();
                        },
                        child: const Text('إغلاق'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
