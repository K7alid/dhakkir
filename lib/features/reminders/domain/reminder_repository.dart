import 'package:dhakkir/features/reminders/domain/reminder.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';

abstract class ReminderRepository {
  /// Every reminder the app ships with, in display order.
  Future<List<Reminder>> catalogue();

  /// The saved settings, or the defaults with the whole catalogue selected.
  Future<ReminderConfig> loadConfig();

  Future<void> saveConfig(ReminderConfig config);
}
