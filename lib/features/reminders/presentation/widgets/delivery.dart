import 'package:flutter/material.dart';

import 'package:dhakkir/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/core/widgets/controls.dart';

/// Sound, popup, and a button that shows the result at once.
class Delivery extends StatelessWidget {
  const Delivery({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = context.watch<RemindersCubit>();
    final config = c.state.config;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('كيف يصلك'),
        SwitchRow(
          title: 'الصوت',
          value: config.playSound,
          onChanged: (v) => c.update(config.copyWith(playSound: v)),
        ),
        if (config.playSound)
          HeldSlider(
            value: config.volume,
            min: .05,
            max: 1,
            divisions: 19,
            label: (v) => arDigits('${(v * 100).round()}٪'),
            name: 'مستوى الصوت',
            onDone: (v) => c.update(config.copyWith(volume: v)),
          ),
        SwitchRow(
          title: 'نافذة على الشاشة',
          value: config.showPopup,
          onChanged: (v) => c.update(config.copyWith(showPopup: v)),
        ),
        if (config.showPopup)
          HeldSlider(
            value: config.popupSeconds.toDouble(),
            min: 3,
            max: 30,
            divisions: 27,
            label: (v) => arCount(
              v.round(),
              one: 'ثانية',
              two: 'ثانيتان',
              few: 'ثوانٍ',
              many: 'ثانية',
            ),
            name: 'مدة ظهور النافذة',
            onDone: (v) => c.update(config.copyWith(popupSeconds: v.round())),
          ),
        if (!config.playSound && !config.showPopup)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'لن تلاحظ التذكير والصوت والنافذة مغلقان معًا.',
              style: uiText(14, color: t.accent),
            ),
          ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: config.reminderIds.isEmpty ? null : c.remindNow,
          child: const Text('جرّب التذكير الآن'),
        ),
      ],
    );
  }
}

/// A slider that reports only when let go, so that a drag reschedules once.
class HeldSlider extends StatefulWidget {
  const HeldSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.label,
    required this.name,
    required this.onDone,
  });

  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double) label;
  final String name;
  final ValueChanged<double> onDone;

  @override
  State<HeldSlider> createState() => _HeldSliderState();
}

class _HeldSliderState extends State<HeldSlider> {
  double? _held;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final v = (_held ?? widget.value).clamp(widget.min, widget.max).toDouble();
    return Row(
      children: [
        Expanded(
          child: Slider(
            value: v,
            min: widget.min,
            max: widget.max,
            divisions: widget.divisions,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            semanticFormatterCallback: (v) =>
                '${widget.name} ${widget.label(v)}',
            onChanged: (v) => setState(() => _held = v),
            onChangeEnd: (v) {
              widget.onDone(v);
              setState(() => _held = null);
            },
          ),
        ),
        SizedBox(
          width: 78 * MediaQuery.textScalerOf(context).scale(10) / 10,
          child: Text(
            widget.label(v),
            textAlign: TextAlign.end,
            style: uiText(14, weight: 500, color: t.ink),
          ),
        ),
      ],
    );
  }
}
