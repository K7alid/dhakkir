import 'package:flutter/material.dart';

import 'package:dhakkir/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';
import 'package:dhakkir/core/theme/theme.dart';
import 'package:dhakkir/core/widgets/controls.dart';

/// Which adhkar are spoken, and in what order.
class AdhkarPicker extends StatelessWidget {
  const AdhkarPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = context.watch<RemindersCubit>();
    final config = c.state.config;
    final all = c.state.catalogue;
    final on = config.reminderIds.toSet();
    final full = all.every((r) => on.contains(r.id));
    void save(Set<String> ids) => c.update(
      config.copyWith(
        reminderIds: [
          // Catalogue order is what "in order" means.
          for (final r in all)
            if (ids.contains(r.id)) r.id,
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'الأذكار التي تسمعها',
          trailing: TextButton(
            style: flushEnd,
            onPressed: () => save(full ? {} : {for (final r in all) r.id}),
            child: Text(full ? 'إلغاء الكل' : 'اختيار الكل'),
          ),
        ),
        if (on.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'لن يصلك تذكير حتى تختار ذكرًا واحدًا على الأقل.',
              style: uiText(14, color: t.accent),
            ),
          ),
        Choice<ReminderOrder>(
          values: const {
            ReminderOrder.random: 'بلا ترتيب',
            ReminderOrder.sequential: 'بالترتيب',
          },
          value: config.order,
          onChanged: (v) => c.update(config.copyWith(order: v)),
        ),
        const SizedBox(height: 8),
        for (final r in all)
          MergeSemantics(
            child: InkWell(
              borderRadius: BorderRadius.circular(Insets.radius),
              onTap: () => save(
                on.contains(r.id) ? ({...on}..remove(r.id)) : {...on, r.id},
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 68),
                child: Row(
                  children: [
                    IgnorePointer(
                      child: Checkbox(
                        value: on.contains(r.id),
                        onChanged: (_) {},
                        side: BorderSide(color: t.inkSoft, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        r.text,
                        style: dhikrText(
                          20,
                          height: 1.8,
                          color: on.contains(r.id) ? t.ink : t.inkSoft,
                        ),
                      ),
                    ),
                    PlayButton(asset: r.audio, label: 'استماع'),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
