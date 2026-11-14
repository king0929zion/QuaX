// Dark mode by the clock: dark from one hour of the day until another, light the rest of the day.

/// Whether [now] falls in the dark hours, from [from]:00 up to (not including) [until]:00. The span may cross
/// midnight (22 → 7). The same hour for both means no dark hours.
bool isDarkScheduled(DateTime now, int from, int until) {
  from %= 24;
  until %= 24;
  if (from == until) return false;
  final h = now.hour;
  return from < until ? h >= from && h < until : h >= from || h < until;
}

/// The next time the scheduled theme changes after [now]: the next [from]:00 or [until]:00.
DateTime nextScheduleChange(DateTime now, int from, int until) {
  DateTime next(int hour) {
    var t = DateTime(now.year, now.month, now.day, hour % 24);
    if (!t.isAfter(now)) t = DateTime(now.year, now.month, now.day + 1, hour % 24);
    return t;
  }

  final a = next(from), b = next(until);
  return a.isBefore(b) ? a : b;
}

/// "22:00" for 22.
String scheduleHourLabel(int hour) => '${(hour % 24).toString().padLeft(2, '0')}:00';
