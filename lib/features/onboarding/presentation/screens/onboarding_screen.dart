import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:dhakkir/core/audio/audio_cubit.dart';
import 'package:dhakkir/core/settings/settings_cubit.dart';
import 'package:dhakkir/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/core/art/mihrab_painter.dart';
import 'package:dhakkir/core/art/sky.dart';
import 'package:dhakkir/core/widgets/clock.dart';
import 'package:dhakkir/features/reminders/domain/journey.dart';
import 'package:dhakkir/features/reminders/presentation/widgets/day_ribbon.dart';
import 'package:dhakkir/features/reminders/presentation/widgets/interval_picker.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/core/widgets/controls.dart';
import 'package:dhakkir/features/reminders/presentation/widgets/permission_row.dart';

/// What it does, how often, and (on phones) what it needs.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  var _step = 0;

  var _leaving = false;

  Future<void> _finish() async {
    if (_leaving) return;
    _leaving = true;
    context.read<AudioCubit>().stop();
    await context.read<SettingsCubit>().finishOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = context.watch<RemindersCubit>();
    final asks = c.state.engine.permissions.isNotEmpty;
    final steps = asks ? 3 : 2;
    final last = _step == steps - 1;
    final body = switch (_step) {
      0 => _what(context, c),
      1 => _often(context, c),
      _ => _needs(context),
    };
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (did, _) {
        if (!did) setState(() => _step--);
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= Insets.wide;
              final now = uiNow();
              final art = _Art(
                key: ValueKey(_step == 0),
                still: _step > 0,
                beads: _step == 1
                    ? journeyBeads(
                        now,
                        now.add(
                          Duration(minutes: c.state.config.intervalMinutes),
                        ),
                      )
                    : 24,
                text: _step == 0 ? c.state.catalogue.first.text : null,
              );
              final words = AnimatedSwitcher(
                duration: Duration(
                  milliseconds: MediaQuery.disableAnimationsOf(context)
                      ? 0
                      : 260,
                ),
                layoutBuilder: (now, old) => Stack(
                  alignment: AlignmentDirectional.topStart,
                  children: [...old, if (now != null) now],
                ),
                child: KeyedSubtree(key: ValueKey(_step), child: body),
              );
              final foot = Row(
                children: [
                  if (_step > 0)
                    TextButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('السابق'),
                    )
                  else
                    Text(
                      '${arDigits(1)} من ${arDigits(steps)}',
                      style: uiText(13, color: t.inkSoft),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: last
                        ? () => _finish()
                        : () => setState(() => _step++),
                    child: Text(last ? 'تم' : 'التالي'),
                  ),
                ],
              );
              if (wide) {
                final h = math.min(box.maxHeight - 96, 720.0);
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 48),
                      child: Row(
                        children: [
                          SizedBox(width: h * .72, height: h, child: art),
                          const SizedBox(width: 72),
                          Expanded(
                            child: SizedBox(
                              height: h,
                              child: Column(
                                children: [
                                  const Spacer(),
                                  words,
                                  const SizedBox(height: 40),
                                  foot,
                                  const Spacer(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }
              final roomy =
                  box.maxHeight > 780 &&
                  MediaQuery.textScalerOf(context).scale(10) < 11.5;
              return Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, inner) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: inner.maxHeight,
                          ),
                          child: Measure(
                            max: 460,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_step == 0 || roomy) ...[
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    height:
                                        inner.maxHeight *
                                        (_step == 0 ? .6 : .38),
                                    child: Center(
                                      child: AspectRatio(
                                        aspectRatio: .8,
                                        child: art,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                ],
                                words,
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                    child: foot,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _head(BuildContext context, String title, String text) {
    final t = Tokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: uiText(26, weight: 600, color: t.ink, height: 1.45),
          ),
        ),
        const SizedBox(height: 8),
        Text(text, style: uiText(16, color: t.inkSoft, height: 1.8)),
      ],
    );
  }

  Widget _what(BuildContext context, RemindersCubit c) {
    final sample = c.state.catalogue.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _head(
          context,
          'صوت يذكّرك بالله',
          'التذكير يعمل من الآن. كلما أتمّت الشمس قوسها سمعت ذكرًا قصيرًا، '
              'حتى لو كان التطبيق مغلقًا.',
        ),
        const SizedBox(height: 10),
        Builder(
          builder: (context) {
            final audio = context.watch<AudioCubit>();
            final on = audio.state == sample.audio;
            return TextButton.icon(
              onPressed: () => audio.toggle(sample.audio),
              icon: Icon(on ? Icons.stop_rounded : Icons.play_arrow_rounded),
              label: Text(on ? 'إيقاف' : 'اسمع مثالًا'),
            );
          },
        ),
      ],
    );
  }

  Widget _often(BuildContext context, RemindersCubit c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _head(
        context,
        'كم مرة تحب أن نذكّرك؟',
        'يذكّرك الآن كل ${arInterval(c.state.config.intervalMinutes)}، ويسكت وقت نومك. '
            'غيّره كما تحب.',
      ),
      const SizedBox(height: 24),
      IntervalPicker(
        minutes: c.state.config.intervalMinutes,
        onChanged: (v) => c.update(c.state.config.copyWith(intervalMinutes: v)),
      ),
      const SizedBox(height: 20),
      DayRibbon(config: c.state.config),
    ],
  );

  Widget _needs(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _head(
        context,
        'ليصلك في وقته',
        'اسمح بما تراه مناسبًا. يمكنك تخطي أي منها والعودة إليها من الإعدادات.',
      ),
      const SizedBox(height: 20),
      const PermissionList(),
    ],
  );
}

/// The arch, with its light travelling once into place.
class _Art extends StatelessWidget {
  const _Art({super.key, required this.still, required this.beads, this.text});

  final bool still;
  final int beads;

  /// A dhikr written on the sky.
  final String? text;

  static const _footing = 44.0;

  @override
  Widget build(BuildContext context) {
    final now = uiNow();
    final sky = Sky.at(now);
    final calm = still || MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, box) {
          final l = MihrabLayout(box.biggest, footing: _footing);
          final o = l.arch.opening;
          final side = l.pathInset + 14;
          return Stack(
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder(
                  tween: Tween(begin: calm ? .36 : .02, end: .36),
                  duration: Duration(milliseconds: calm ? 0 : 2200),
                  curve: Curves.easeOutCubic,
                  builder: (context, p, _) => CustomPaint(
                    painter: MihrabPainter(
                      sky: sky,
                      tokens: Tokens.of(context),
                      dark: Theme.of(context).brightness == Brightness.dark,
                      progress: p,
                      beads: beads,
                      moon: moonPhase(now),
                      footing: _footing,
                    ),
                  ),
                ),
              ),
              if (text != null)
                Positioned.fromRect(
                  rect: Rect.fromLTRB(
                    o.left + side,
                    o.top + o.height * .3,
                    o.right - side,
                    l.horizon - 10,
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: o.width - 2 * side,
                        child: Text(
                          text!,
                          textAlign: TextAlign.center,
                          textScaler: TextScaler.noScaling,
                          style: dhikrText(
                            (o.width * .105).clamp(22, 40),
                            color: sky.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
