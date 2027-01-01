import 'package:flutter/material.dart';

import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/features/reminders/domain/journey.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/core/widgets/controls.dart';

/// Seven ready intervals and one of the user's own, as a block of eight.
class IntervalPicker extends StatelessWidget {
  const IntervalPicker({
    super.key,
    required this.minutes,
    required this.onChanged,
  });

  final int minutes;
  final ValueChanged<int> onChanged;

  static const presets = [5, 10, 15, 30, 60, 120, 180];

  @override
  Widget build(BuildContext context) {
    final custom = !presets.contains(minutes);
    Widget tile(int i) {
      if (i == presets.length) {
        return ChoiceTile(
          outlined: true,
          minHeight: 72,
          selected: custom,
          onTap: () async {
            final v = await showDialog<int>(
              context: context,
              builder: (_) => _CustomInterval(minutes),
            );
            if (v != null) onChanged(v);
          },
          child: custom
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    arInterval(minutes).replaceFirst(' و', '\nو'),
                    textAlign: TextAlign.center,
                  ),
                )
              : const Text('مدة\nأخرى', textAlign: TextAlign.center),
        );
      }
      final m = presets[i];
      return ChoiceTile(
        outlined: true,
        minHeight: 72,
        selected: m == minutes,
        onTap: () => onChanged(m),
        child: FittedBox(fit: BoxFit.scaleDown, child: _name(m)),
      );
    }

    return Column(
      children: [
        for (final row in const [0, 4])
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : 8),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = row; i < row + 4; i++) ...[
                    if (i > row) const SizedBox(width: 8),
                    Expanded(child: tile(i)),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _name(int m) {
    final words = arMinutes(m).split(' ');
    if (words.length == 1) {
      return Text(
        m == 120 ? 'ساعتان' : words.first,
        style: const TextStyle(fontSize: 17),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(words.first, style: const TextStyle(fontSize: 24, height: 1.25)),
        Text(words.last, style: const TextStyle(fontSize: 13, height: 1.5)),
      ],
    );
  }
}

class _CustomInterval extends StatefulWidget {
  const _CustomInterval(this.minutes);

  final int minutes;

  @override
  State<_CustomInterval> createState() => _CustomIntervalState();
}

class _CustomIntervalState extends State<_CustomInterval> {
  /// Stops of the slider; the buttons reach every minute between them.
  static const _stops = [
    1, 2, 3, 5, 7, 10, 12, 15, 20, 25, 30, 40, 45, 50, 60, 75, 90, 105, 120, //
    150, 180, 240, 300, 360, 480, 600, 720,
  ];

  late var _value = widget.minutes;

  void _set(int v) => setState(() => _value = v.clamp(1, 720));

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final at = _stops.lastIndexWhere((s) => s <= _value);
    return AlertDialog(
      title: const Text('ذكّرني كل'),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'إنقاص دقيقة',
                  onPressed: () => _set(_value - 1),
                  icon: const Icon(Icons.remove_rounded),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      arInterval(_value),
                      style: uiText(24, weight: 600, color: t.ink),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'زيادة دقيقة',
                  onPressed: () => _set(_value + 1),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            Slider(
              value: at.toDouble(),
              max: _stops.length - 1,
              divisions: _stops.length - 1,
              semanticFormatterCallback: (_) => arInterval(_value),
              onChanged: (v) => _set(_stops[v.round()]),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _value),
          child: const Text('اعتماد'),
        ),
      ],
    );
  }
}
