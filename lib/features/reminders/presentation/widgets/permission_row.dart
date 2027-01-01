import 'package:flutter/material.dart';

import 'package:dhakkir/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dhakkir/features/reminders/domain/reminder_engine.dart';
import 'package:dhakkir/core/theme/theme.dart';

// Battery comes early: Android allows exact alarms along with it.
const _about = {
  EnginePermission.notifications: ('الإشعارات', 'ليظهر الذكر على شاشتك.'),
  EnginePermission.batteryUnrestricted: (
    'العمل في الخلفية',
    'حتى لا يوقفه الهاتف لتوفير البطارية.',
  ),
  EnginePermission.overlay: (
    'الظهور فوق التطبيقات',
    'لتظهر نافذة الذكر وأنت داخل تطبيق آخر.',
  ),
  EnginePermission.exactAlarm: (
    'المواعيد الدقيقة',
    'ليأتي التذكير في وقته لا بعده.',
  ),
};

/// Every permission this device knows, in order of how much it matters.
class PermissionList extends StatelessWidget {
  const PermissionList({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = context.watch<RemindersCubit>();
    final status = c.state.engine;
    return Column(
      children: [
        for (final MapEntry(key: p, value: (title, why)) in _about.entries)
          if (status.permissions[p] case final granted?)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: uiText(16, weight: 500, color: t.ink),
                          ),
                          Text(why, style: uiText(13.5, color: t.inkSoft)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (granted)
                    Row(
                      children: [
                        Icon(Icons.check_rounded, size: 20, color: t.primary),
                        const SizedBox(width: 6),
                        Text(
                          'مسموح',
                          style: uiText(14, weight: 500, color: t.primary),
                        ),
                        const SizedBox(width: 12),
                      ],
                    )
                  else
                    OutlinedButton(
                      onPressed: () => c.requestPermission(p),
                      child: Text('السماح', semanticsLabel: 'السماح: $title'),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}
