import 'package:flutter/foundation.dart';

import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';

/// Things the OS can withhold. Empty on desktop.
enum EnginePermission {
  notifications,
  exactAlarm,
  batteryUnrestricted,
  overlay,
}

@immutable
class EngineStatus {
  const EngineStatus({
    this.nextFire,
    this.pausedUntil,
    this.permissions = const {},
  });

  /// Local time of the next reminder; null when off.
  final DateTime? nextFire;
  final DateTime? pausedUntil;

  /// Only permissions that matter on this device; value = granted.
  final Map<EnginePermission, bool> permissions;
}

/// Delivers reminders while the UI is closed. One implementation per platform.
abstract class ReminderEngine {
  ValueListenable<EngineStatus> get status;

  /// Emits a reminder id when the user opens the app from a popup.
  Stream<String> get onOpenReminder;

  Future<void> init();

  /// Stores [config] where the background side can read it and reschedules.
  /// [catalogue] is every known reminder, not just the selected ones.
  Future<void> apply(ReminderConfig config, List<Reminder> catalogue);

  /// Shows a reminder now, through the very same path a scheduled one takes.
  Future<void> fireNow([String? reminderId]);

  /// Silences reminders until [until]; null resumes.
  Future<void> pauseUntil(DateTime? until);

  /// Sends the user to the matching system prompt or settings page.
  Future<void> requestPermission(EnginePermission permission);

  /// Re-reads OS state, e.g. after returning from system settings.
  Future<void> refresh();
}
