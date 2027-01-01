import 'dart:convert';

enum ReminderMode { interval, fixedTimes }

enum ReminderOrder { random, sequential }

/// A daily window in minutes-from-midnight, `[start, end)`. May wrap midnight.
class QuietHours {
  const QuietHours(this.start, this.end);

  final int start;
  final int end;

  bool contains(DateTime t) {
    if (start == end) return false;
    final m = t.hour * 60 + t.minute;
    return start < end ? (m >= start && m < end) : (m >= start || m < end);
  }

  /// Returns [t] unchanged when it is outside the window, otherwise the moment
  /// the window ends.
  DateTime pushOut(DateTime t) {
    if (!contains(t)) return t;
    final sameDay = DateTime(t.year, t.month, t.day, end ~/ 60, end % 60);
    return sameDay.isAfter(t)
        ? sameDay
        : DateTime(t.year, t.month, t.day + 1, end ~/ 60, end % 60);
  }
}

/// Everything a reminder engine needs to know. The JSON form is the contract
/// with the native Android side, so keep keys in sync with `docs/CONTRACTS.md`.
class ReminderConfig {
  const ReminderConfig({
    this.enabled = true,
    this.mode = ReminderMode.interval,
    this.intervalMinutes = 15,
    this.fixedTimes = const [480, 780, 960, 1140, 1320],
    this.reminderIds = const [],
    this.order = ReminderOrder.random,
    this.quietEnabled = true,
    this.quietStart = 23 * 60,
    this.quietEnd = 6 * 60,
    this.playSound = true,
    this.volume = 0.8,
    this.showPopup = true,
    this.popupSeconds = 8,
    this.launchAtStartup = true,
  });

  final bool enabled;
  final ReminderMode mode;
  final int intervalMinutes;

  /// Minutes from midnight, sorted ascending, no duplicates.
  final List<int> fixedTimes;

  /// Ids from `assets/data/reminders.json` the user wants to hear.
  final List<String> reminderIds;
  final ReminderOrder order;

  /// Quiet hours affect interval mode only: a fixed time is an explicit choice.
  final bool quietEnabled;
  final int quietStart;
  final int quietEnd;
  final bool playSound;
  final double volume;
  final bool showPopup;
  final int popupSeconds;

  /// Desktop only.
  final bool launchAtStartup;

  QuietHours? get quiet =>
      quietEnabled ? QuietHours(quietStart, quietEnd) : null;

  /// The next moment a reminder is due strictly after [from], or null when
  /// nothing should ever fire. Kotlin mirrors this in `Schedule.kt`; both sides
  /// are tested against `test/fixtures/schedule_vectors.json`.
  DateTime? nextFire(DateTime from) {
    if (!enabled || reminderIds.isEmpty) return null;
    switch (mode) {
      case ReminderMode.interval:
        final t = from.add(Duration(minutes: intervalMinutes));
        return quiet?.pushOut(t) ?? t;
      case ReminderMode.fixedTimes:
        for (var day = 0; day <= 1; day++) {
          for (final m in [...fixedTimes]..sort()) {
            final t = DateTime(
                from.year, from.month, from.day + day, m ~/ 60, m % 60);
            if (t.isAfter(from)) return t;
          }
        }
        return null;
    }
  }

  ReminderConfig copyWith({
    bool? enabled,
    ReminderMode? mode,
    int? intervalMinutes,
    List<int>? fixedTimes,
    List<String>? reminderIds,
    ReminderOrder? order,
    bool? quietEnabled,
    int? quietStart,
    int? quietEnd,
    bool? playSound,
    double? volume,
    bool? showPopup,
    int? popupSeconds,
    bool? launchAtStartup,
  }) =>
      ReminderConfig(
        enabled: enabled ?? this.enabled,
        mode: mode ?? this.mode,
        intervalMinutes: intervalMinutes ?? this.intervalMinutes,
        fixedTimes: fixedTimes ?? this.fixedTimes,
        reminderIds: reminderIds ?? this.reminderIds,
        order: order ?? this.order,
        quietEnabled: quietEnabled ?? this.quietEnabled,
        quietStart: quietStart ?? this.quietStart,
        quietEnd: quietEnd ?? this.quietEnd,
        playSound: playSound ?? this.playSound,
        volume: volume ?? this.volume,
        showPopup: showPopup ?? this.showPopup,
        popupSeconds: popupSeconds ?? this.popupSeconds,
        launchAtStartup: launchAtStartup ?? this.launchAtStartup,
      );

  Map<String, Object?> toJson() => {
        'enabled': enabled,
        'mode': mode.name,
        'intervalMinutes': intervalMinutes,
        'fixedTimes': fixedTimes,
        'reminderIds': reminderIds,
        'order': order.name,
        'quietEnabled': quietEnabled,
        'quietStart': quietStart,
        'quietEnd': quietEnd,
        'playSound': playSound,
        'volume': volume,
        'showPopup': showPopup,
        'popupSeconds': popupSeconds,
        'launchAtStartup': launchAtStartup,
      };

  factory ReminderConfig.fromJson(Map<String, Object?> j) {
    const d = ReminderConfig();
    return ReminderConfig(
      enabled: j['enabled'] as bool? ?? d.enabled,
      mode: ReminderMode.values.asNameMap()[j['mode']] ?? d.mode,
      intervalMinutes: j['intervalMinutes'] as int? ?? d.intervalMinutes,
      fixedTimes: (j['fixedTimes'] as List?)?.cast<int>() ?? d.fixedTimes,
      reminderIds:
          (j['reminderIds'] as List?)?.cast<String>() ?? d.reminderIds,
      order: ReminderOrder.values.asNameMap()[j['order']] ?? d.order,
      quietEnabled: j['quietEnabled'] as bool? ?? d.quietEnabled,
      quietStart: j['quietStart'] as int? ?? d.quietStart,
      quietEnd: j['quietEnd'] as int? ?? d.quietEnd,
      playSound: j['playSound'] as bool? ?? d.playSound,
      volume: (j['volume'] as num?)?.toDouble() ?? d.volume,
      showPopup: j['showPopup'] as bool? ?? d.showPopup,
      popupSeconds: j['popupSeconds'] as int? ?? d.popupSeconds,
      launchAtStartup: j['launchAtStartup'] as bool? ?? d.launchAtStartup,
    );
  }

  String encode() => jsonEncode(toJson());

  static ReminderConfig decode(String s) =>
      ReminderConfig.fromJson((jsonDecode(s) as Map).cast<String, Object?>());
}
