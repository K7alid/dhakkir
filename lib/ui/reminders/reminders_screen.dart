import 'package:flutter/material.dart';

import '../../core/app_controller.dart';
import '../../core/arabic.dart';
import '../../core/models/reminder_config.dart';
import '../home/journey.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import 'adhkar_picker.dart';
import 'day_ribbon.dart';
import 'delivery.dart';
import 'fixed_times.dart';
import 'interval_picker.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final safe = MediaQuery.paddingOf(context);
      if (box.maxWidth < 740) {
        return ListView(
          padding: EdgeInsets.fromLTRB(
            Insets.page,
            safe.top + 16,
            Insets.page,
            36,
          ),
          children: const [
            Measure(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Headline(),
                  SizedBox(height: 18),
                  _Schedule(),
                  SizedBox(height: 28),
                  Delivery(),
                  SizedBox(height: 28),
                  AdhkarPicker(),
                ],
              ),
            ),
          ],
        );
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(40, 32, 40, 40),
        children: const [
          Measure(
            max: 1120,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Headline(),
                SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 11,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Schedule(),
                          SizedBox(height: 32),
                          Delivery(),
                        ],
                      ),
                    ),
                    SizedBox(width: 64),
                    Expanded(flex: 10, child: AdhkarPicker()),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// The settings below, read back as one sentence.
class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = AppScope.of(context).config;
    final n = firesInDay(c).length;
    final times = arCount(
      n,
      one: 'مرة واحدة',
      two: 'مرتين',
      few: 'مرات',
      many: 'مرة',
    );
    final String line;
    if (!c.enabled) {
      line = 'التذكير متوقف الآن. ما تغيّره هنا يُحفظ إلى أن تشغّله.';
    } else if (c.mode == ReminderMode.fixedTimes) {
      line = n == 0
          ? 'لم تضف وقتًا بعد.'
          : '$times في اليوم، في الأوقات التي اخترتها.';
    } else {
      line = 'كل ${arInterval(c.intervalMinutes)}، نحو $times في اليوم.';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text('التذكير', style: uiText(24, weight: 600, color: t.ink)),
        ),
        Text(line, style: uiText(15, color: t.inkSoft)),
      ],
    );
  }
}

class _Schedule extends StatelessWidget {
  const _Schedule();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = app.config;
    final every = c.mode == ReminderMode.interval;
    Widget time(String word, int at, ReminderConfig Function(int) put) =>
        Expanded(
          child: OutlinedButton(
            onPressed: () async {
              final v = await pickTime(
                context,
                at,
                title: 'ساعات الهدوء $word',
              );
              if (v != null) app.updateConfig(put(v));
            },
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('$word ${arTime(at)}'),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Choice<ReminderMode>(
          values: const {
            ReminderMode.interval: 'كل فترة',
            ReminderMode.fixedTimes: 'أوقات محددة',
          },
          value: c.mode,
          onChanged: (v) => app.updateConfig(c.copyWith(mode: v)),
        ),
        const SizedBox(height: 16),
        if (every)
          IntervalPicker(
            minutes: c.intervalMinutes,
            onChanged: (v) => app.updateConfig(c.copyWith(intervalMinutes: v)),
          )
        else
          FixedTimes(
            times: c.fixedTimes,
            onChanged: (v) => app.updateConfig(c.copyWith(fixedTimes: v)),
          ),
        const SizedBox(height: 20),
        if (every)
          SwitchRow(
            title: 'ساعات الهدوء',
            hint: 'لا يصلك فيها أي تذكير',
            value: c.quietEnabled,
            onChanged: (v) => app.updateConfig(c.copyWith(quietEnabled: v)),
          ),
        DayRibbon(
          config: c,
          onQuiet: (s, e) =>
              app.updateConfig(c.copyWith(quietStart: s, quietEnd: e)),
        ),
        if (every && c.quietEnabled) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              time('من', c.quietStart, (v) => c.copyWith(quietStart: v)),
              const SizedBox(width: 12),
              time('إلى', c.quietEnd, (v) => c.copyWith(quietEnd: v)),
            ],
          ),
        ],
      ],
    );
  }
}
