import 'package:flutter/material.dart';

import '../../core/app_controller.dart';
import '../../core/services/reminder_engine.dart';
import '../theme.dart';

const _about = {
  EnginePermission.notifications: ('الإشعارات', 'ليظهر الذكر على شاشتك.'),
  EnginePermission.overlay: (
    'الظهور فوق التطبيقات',
    'لتظهر نافذة الذكر وأنت داخل تطبيق آخر.',
  ),
  EnginePermission.exactAlarm: (
    'المواعيد الدقيقة',
    'ليأتي التذكير في وقته لا بعده.',
  ),
  EnginePermission.batteryUnrestricted: (
    'العمل في الخلفية',
    'حتى لا يوقفه الهاتف لتوفير البطارية.',
  ),
};

/// Every permission this device knows, in order of how much it matters.
class PermissionList extends StatelessWidget {
  const PermissionList({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final engine = AppScope.of(context).engine;
    return ValueListenableBuilder(
      valueListenable: engine.status,
      builder: (context, status, _) => Column(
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
                        onPressed: () => engine.requestPermission(p),
                        child: Text('السماح', semanticsLabel: 'السماح: $title'),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
