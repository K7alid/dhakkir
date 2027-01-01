import 'package:flutter/material.dart';

import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/core/theme/theme.dart';

Future<int?> pickTime(
  BuildContext context,
  int minutes, {
  String? title,
}) async {
  final v = await showTimePicker(
    context: context,
    helpText: title,
    initialTime: TimeOfDay(hour: minutes ~/ 60 % 24, minute: minutes % 60),
  );
  return v == null ? null : v.hour * 60 + v.minute;
}

/// The list of fixed times: tap one to move it, its cross to drop it.
class FixedTimes extends StatelessWidget {
  const FixedTimes({super.key, required this.times, required this.onChanged});

  final List<int> times;
  final ValueChanged<List<int>> onChanged;

  void _put(Iterable<int> v) => onChanged(v.toSet().toList()..sort());

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Insets.radius),
      side: BorderSide(color: t.line),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in times)
              Material(
                color: t.surface,
                shape: shape,
                clipBehavior: Clip.antiAlias,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () async {
                        final v = await pickTime(
                          context,
                          m,
                          title: 'تغيير الوقت',
                        );
                        if (v != null) _put([...times.where((x) => x != m), v]);
                      },
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 50),
                        padding: const EdgeInsetsDirectional.only(
                          start: 16,
                          end: 4,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          arTime(m),
                          style: uiText(16, weight: 500, color: t.ink),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'حذف ${arTime(m)}',
                      onPressed: () => _put(times.where((x) => x != m)),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: t.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            OutlinedButton.icon(
              onPressed: () async {
                final v = await pickTime(
                  context,
                  times.isEmpty ? 480 : (times.last + 60) % 1440,
                  title: 'إضافة وقت',
                );
                if (v != null) _put([...times, v]);
              },
              style: OutlinedButton.styleFrom(foregroundColor: t.primary),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('إضافة وقت'),
            ),
          ],
        ),
        if (times.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'لن يصلك تذكير حتى تضيف وقتًا واحدًا على الأقل.',
              style: uiText(14, color: t.accent),
            ),
          ),
      ],
    );
  }
}
