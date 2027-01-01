import 'package:flutter/material.dart';

import '../../core/app_controller.dart';
import '../../core/arabic.dart';
import '../../core/data/adhkar_repository.dart';
import '../../core/models/adhkar.dart';
import '../../core/services/reminder_engine.dart';
import '../clock.dart';
import '../theme.dart';
import '../widgets/category_tile.dart';
import '../widgets/controls.dart';

/// The texts being repeated, set as one line of calligraphy.
class Repeating extends StatelessWidget {
  const Repeating({super.key, required this.onEdit});

  final VoidCallback onEdit;

  static const _shown = 4;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = AppScope.of(context);
    final on = [
      for (final r in c.repo.reminders)
        if (c.config.reminderIds.contains(r.id)) r,
    ];
    final more = on.length - _shown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'ما يتردد عليك',
          trailing: TextButton(
            style: flushEnd,
            onPressed: onEdit,
            child: const Text('اختيار الأذكار'),
          ),
        ),
        if (on.isEmpty)
          Text('لم تختر ذكرًا بعد.', style: uiText(15, color: t.inkSoft))
        else
          Text.rich(
            TextSpan(
              children: [
                for (final (i, r) in on.take(_shown).indexed) ...[
                  if (i > 0)
                    TextSpan(
                      text: '   •   ',
                      style: uiText(12, color: t.inkSoft),
                    ),
                  TextSpan(text: r.text),
                ],
                if (more > 0)
                  TextSpan(
                    text:
                        '   و${arCount(more, one: 'ذكر آخر', two: 'ذكران آخران', few: 'أخرى', many: 'أخرى')}',
                    style: uiText(14, color: t.inkSoft),
                  ),
              ],
            ),
            style: dhikrText(21, color: t.ink, height: 2),
          ),
      ],
    );
  }
}

/// What suits this hour, then the user's own shelf.
class Suggested extends StatelessWidget {
  const Suggested({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = AppScope.of(context);
    final hour = uiNow().hour;
    final sleep = hour >= 21 || hour < 4;
    final ids = sleep
        ? const [AdhkarRepository.sleepId, AdhkarRepository.morningEveningId]
        : const [AdhkarRepository.morningEveningId, AdhkarRepository.sleepId];
    final favourites = [
      for (final cat in c.repo.categories)
        if (c.favorites.contains(cat.id) && !ids.contains(cat.id)) cat,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(switch (hour) {
          >= 4 && < 11 => 'لهذا الصباح',
          >= 11 && < 15 => 'اقرأ الآن',
          >= 15 && < 21 => 'لهذا المساء',
          _ => 'قبل النوم',
        }),
        for (final (i, id) in ids.indexed)
          if (c.repo.category(id) case final cat?)
            CategoryTile(cat, active: i == 0, snippet: _taste(cat)),
        const SizedBox(height: 20),
        const SectionTitle('المفضلة'),
        if (favourites.isEmpty)
          Text(
            'علّم أي باب من الأذكار ليظهر هنا.',
            style: uiText(14, color: t.inkSoft),
          )
        else
          for (final cat in favourites) CategoryTile(cat),
      ],
    );
  }

  String _taste(AdhkarCategory c) {
    final s = c.items.first.text.replaceAll(RegExp(r'^[\s(«﴿"]+'), '');
    return s.length > 200 ? s.substring(0, 200) : s;
  }
}

/// One quiet line when something the reminders need is switched off.
class PermissionNotice extends StatelessWidget {
  const PermissionNotice({super.key});

  static const _lines = {
    EnginePermission.notifications: 'الإشعارات مغلقة، فلن يظهر لك التذكير.',
    EnginePermission.overlay: 'النافذة المنبثقة غير مسموحة بعد.',
    EnginePermission.exactAlarm: 'قد يتأخر التذكير عن موعده.',
    EnginePermission.batteryUnrestricted:
        'توفير البطارية قد يوقف التذكير في الخلفية.',
  };

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = AppScope.of(context);
    return ValueListenableBuilder(
      valueListenable: c.engine.status,
      builder: (context, status, _) {
        EnginePermission? missing;
        for (final p in _lines.keys) {
          final wanted = p != EnginePermission.overlay || c.config.showPopup;
          if (status.permissions[p] == false && wanted) {
            missing = p;
            break;
          }
        }
        if (missing == null || !c.config.enabled) {
          return const SizedBox.shrink();
        }
        final need = missing;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: t.surface,
              border: Border.all(color: t.line),
              borderRadius: BorderRadius.circular(Insets.radius),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        _lines[need]!,
                        style: uiText(13.5, color: t.ink),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => c.engine.requestPermission(need),
                    child: const Text('السماح'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
