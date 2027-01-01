import 'package:dhakkir/core/utils/arabic.dart';
import 'package:dhakkir/features/reminders/domain/reminder_config.dart';

/// When the wait for [next] began, so the sun can be placed along its arc.
/// The engine reports only the end of the wait; the start follows from the
/// schedule itself.
DateTime journeyStart(ReminderConfig c, DateTime next, DateTime now) {
  DateTime start;
  if (c.mode == ReminderMode.interval) {
    start = next.subtract(Duration(minutes: c.intervalMinutes));
    // Pushed out of quiet hours: the wait spans the whole silence.
    if (start.isAfter(now) && c.quietEnabled) {
      final length = (c.quietEnd - c.quietStart + 1440) % 1440;
      start = next.subtract(Duration(minutes: length));
    }
  } else {
    start = next.subtract(const Duration(days: 1));
    for (final m in c.fixedTimes) {
      for (final day in const [0, 1]) {
        final t = DateTime(
          next.year,
          next.month,
          next.day - day,
          m ~/ 60,
          m % 60,
        );
        if (t.isBefore(next) && t.isAfter(start)) start = t;
      }
    }
  }
  return start.isAfter(now) ? now : start;
}

double journeyProgress(DateTime start, DateTime next, DateTime now) {
  final whole = next.difference(start).inMilliseconds;
  if (whole <= 0) return 1;
  return (now.difference(start).inMilliseconds / whole).clamp(0, 1).toDouble();
}

/// Marks along the arc: a minute each for short waits, coarser for long ones.
int journeyBeads(DateTime start, DateTime next) {
  final minutes = next.difference(start).inSeconds / 60;
  for (final unit in const [1, 5, 10, 15, 30, 60]) {
    if (minutes / unit <= 36) return (minutes / unit).round().clamp(1, 36);
  }
  return 36;
}

/// `٤:٣٢` or `٢:٠٤:٣٢`.
String countdown(Duration left) {
  final s = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  String two(int n) => n.toString().padLeft(2, '0');
  final h = s ~/ 3600, m = s ~/ 60 % 60;
  return arDigits(h > 0 ? '$h:${two(m)}:${two(s % 60)}' : '$m:${two(s % 60)}');
}

/// The same, as a screen reader should say it.
String countdownSpoken(Duration left) {
  final m = (left.inSeconds / 60).ceil();
  if (m <= 1) return 'أقل من دقيقة';
  final h = m ~/ 60, r = m % 60;
  return [if (h > 0) arMinutes(h * 60), if (r > 0) arMinutes(r)].join(' و');
}

/// `كل ربع ساعة` style summary of when reminders come.
String scheduleSummary(ReminderConfig c) {
  if (c.mode == ReminderMode.interval) {
    return 'كل ${arInterval(c.intervalMinutes)}';
  }
  return arCount(
    c.fixedTimes.length,
    one: 'مرة في اليوم',
    two: 'مرتين في اليوم',
    few: 'مرات في اليوم',
    many: 'مرة في اليوم',
  );
}

/// [arMinutes] for intervals mixing hours and minutes too.
String arInterval(int minutes) => minutes < 60 || minutes % 60 == 0
    ? arMinutes(minutes)
    : '${arMinutes(minutes ~/ 60 * 60)} و${arMinutes(minutes % 60)}';

int minutesOfDay(DateTime t) => t.hour * 60 + t.minute;
