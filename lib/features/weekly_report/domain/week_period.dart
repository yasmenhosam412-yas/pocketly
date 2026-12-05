/// A Saturday–Friday week, matching the Egyptian week.
class WeekPeriod {
  final DateTime start;
  final DateTime end;

  const WeekPeriod({required this.start, required this.end});

  /// The latest Saturday–Friday week that has fully ended.
  factory WeekPeriod.lastCompleted(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    var daysSinceFriday = (today.weekday - DateTime.friday) % 7;
    if (daysSinceFriday < 0) daysSinceFriday += 7;
    final end = daysSinceFriday == 0
        ? today.subtract(const Duration(days: 7))
        : today.subtract(Duration(days: daysSinceFriday));
    return WeekPeriod(
      start: end.subtract(const Duration(days: 6)),
      end: end,
    );
  }

  WeekPeriod previous() {
    return WeekPeriod(
      start: start.subtract(const Duration(days: 7)),
      end: end.subtract(const Duration(days: 7)),
    );
  }

  bool contains(DateTime date) {
    final local = date.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  List<DateTime> get days =>
      List.generate(7, (index) => start.add(Duration(days: index)));
}
