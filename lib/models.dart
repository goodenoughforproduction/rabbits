import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Strips the time of day. Uses the calendar date only, so DST can't shift it.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Whole calendar days from [a] to [b], independent of DST.
int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

String formatMinutes(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

/// English month and weekday names used in labels.
const monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Kinds of schedule. [everyNDays] is legacy: tasks saved before the new task
/// flow keep working, but the flow no longer offers it.
enum RepeatKind {
  once,
  hourly,
  daily,
  weekly,
  monthly,
  monthlyDays,
  annually,
  everyNDays,
}

/// Where a task moves when its date falls on a non-working day.
enum DateShift { none, before, after }

/// Weekends are the only non-working days for now. Public holidays need a
/// regional calendar, which the app does not have. Add them here.
bool isNonWorkingDay(DateTime d) =>
    d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

const weekDaysSet = {1, 2, 3, 4, 5};
const weekendSet = {6, 7};

String ordinal(int n) {
  final suffix = (n % 100 >= 11 && n % 100 <= 13)
      ? 'th'
      : switch (n % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$n$suffix';
}

class Task {
  Task({
    required this.id,
    required this.title,
    required this.kind,
    required this.startDate,
    this.description = '',
    this.weekdays = const {},
    this.interval = 1,
    this.timeMinutes,
    this.dayTimes = const {},
    this.reminder = false,
    this.hourlyEvery = 1,
    this.hourlyStart,
    this.hourlyEnd,
    this.useTaskableHours = false,
    this.monthDays = const {},
    this.month,
    this.shift = DateShift.none,
  });

  final String id;
  final String title;
  final String description;
  final RepeatKind kind;

  /// First day the task applies. For [RepeatKind.once] it is the day itself.
  final DateTime startDate;

  /// DateTime.monday..DateTime.sunday. Used by weekly tasks.
  final Set<int> weekdays;

  /// Days between occurrences. Legacy [RepeatKind.everyNDays] only.
  final int interval;

  /// Time of day as minutes after midnight, or null for no time.
  final int? timeMinutes;

  /// Weekly tasks only: a time for single weekdays, overriding [timeMinutes].
  final Map<int, int> dayTimes;

  /// Notify at the task's time(s). Needs a time.
  final bool reminder;

  /// Hourly tasks: step in hours and the active window in minutes after
  /// midnight. With [useTaskableHours], the app settings supply the window.
  final int hourlyEvery;
  final int? hourlyStart;
  final int? hourlyEnd;
  final bool useTaskableHours;

  /// Days of the month (1..31) for monthly tasks. A day a month lacks falls on
  /// that month's last day. Annual tasks use one day together with [month].
  final Set<int> monthDays;
  final int? month;

  /// Monthly and annual tasks: move off weekends.
  final DateShift shift;

  DateTime _shifted(DateTime d) {
    if (shift == DateShift.none) return d;
    final step = shift == DateShift.after ? 1 : -1;
    var x = d;
    while (isNonWorkingDay(x)) {
      x = DateTime(x.year, x.month, x.day + step);
    }
    return x;
  }

  bool occursOn(DateTime day) {
    final d = dateOnly(day);
    final delta = daysBetween(startDate, d);
    if (delta < 0) return false;
    switch (kind) {
      case RepeatKind.once:
        return delta == 0;
      case RepeatKind.hourly:
      case RepeatKind.daily:
        return true;
      case RepeatKind.weekly:
        return weekdays.contains(d.weekday);
      case RepeatKind.everyNDays:
        return delta % interval == 0;
      case RepeatKind.monthly:
      case RepeatKind.monthlyDays:
        // A shift can pull a date into the neighbouring month, so check those.
        for (var m = -1; m <= 1; m++) {
          final first = DateTime(d.year, d.month + m, 1);
          final last = DateTime(first.year, first.month + 1, 0).day;
          for (final md in monthDays) {
            final base = DateTime(
              first.year,
              first.month,
              md > last ? last : md,
            );
            if (_shifted(base) == d) return true;
          }
        }
        return false;
      case RepeatKind.annually:
        if (month == null || monthDays.isEmpty) return false;
        for (var y = d.year - 1; y <= d.year + 1; y++) {
          final last = DateTime(y, month! + 1, 0).day;
          final md = monthDays.first;
          if (_shifted(DateTime(y, month!, md > last ? last : md)) == d) {
            return true;
          }
        }
        return false;
    }
  }

  /// The single time of day on [day], if any. Not used for hourly tasks.
  int? timeOn(DateTime day) => dayTimes[day.weekday] ?? timeMinutes;

  /// Hourly tasks: every time in the active window, given the app's
  /// taskable hours.
  List<int> hourlyTimes(int taskableStart, int taskableEnd) {
    final start = useTaskableHours
        ? taskableStart
        : (hourlyStart ?? taskableStart);
    final end = useTaskableHours ? taskableEnd : (hourlyEnd ?? taskableEnd);
    return [for (var t = start; t <= end; t += hourlyEvery * 60) t];
  }

  /// Minutes after midnight at which to notify on [day].
  List<int> reminderTimes(DateTime day, int taskableStart, int taskableEnd) {
    if (!reminder) return const [];
    if (kind == RepeatKind.hourly) {
      return hourlyTimes(taskableStart, taskableEnd);
    }
    final t = timeOn(day);
    return t == null ? const [] : [t];
  }

  /// Sort key for the day list. Untimed tasks go last.
  int sortKey(DateTime day, int taskableStart, int taskableEnd) {
    if (kind == RepeatKind.hourly) {
      return hourlyTimes(taskableStart, taskableEnd).firstOrNull ?? 24 * 60;
    }
    return timeOn(day) ?? 24 * 60;
  }

  String get repeatLabel {
    final parts = <String>[_kindLabel];
    if (kind != RepeatKind.hourly) {
      if (dayTimes.isNotEmpty) {
        parts.add('times per day');
      } else if (timeMinutes != null) {
        parts.add('at ${formatMinutes(timeMinutes!)}');
      }
    }
    if (reminder) parts.add('reminder');
    if (shift != DateShift.none) {
      parts.add('moves ${shift.name} weekends');
    }
    return parts.join(' · ');
  }

  String get _kindLabel {
    switch (kind) {
      case RepeatKind.once:
        return 'Once, ${monthNames[startDate.month - 1]} ${startDate.day}, ${startDate.year}';
      case RepeatKind.hourly:
        final every = hourlyEvery == 1 ? 'hour' : '$hourlyEvery hours';
        final window = useTaskableHours || hourlyStart == null
            ? 'taskable hours'
            : '${formatMinutes(hourlyStart!)}-${formatMinutes(hourlyEnd ?? 0)}';
        return 'Every $every, $window';
      case RepeatKind.daily:
        return 'Every day';
      case RepeatKind.weekly:
        if (setEquals(weekdays, weekDaysSet)) return 'Week days';
        if (setEquals(weekdays, weekendSet)) return 'Weekends';
        const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final days = weekdays.toList()..sort();
        return days.map((d) => names[d - 1]).join(', ');
      case RepeatKind.monthly:
      case RepeatKind.monthlyDays:
        final days = monthDays.toList()..sort();
        return 'Monthly on the ${days.map(ordinal).join(', ')}';
      case RepeatKind.annually:
        return 'Every ${monthNames[(month ?? 1) - 1]} ${monthDays.firstOrNull ?? 1}';
      case RepeatKind.everyNDays:
        return interval == 1 ? 'Every day' : 'Every $interval days';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'kind': kind.name,
    'start': dayKey(startDate),
    'weekdays': weekdays.toList(),
    'interval': interval,
    'time': timeMinutes,
    'dayTimes': dayTimes.map((k, v) => MapEntry('$k', v)),
    'remind': reminder,
    'hourlyEvery': hourlyEvery,
    'hourlyStart': hourlyStart,
    'hourlyEnd': hourlyEnd,
    'useTaskableHours': useTaskableHours,
    'monthDays': monthDays.toList(),
    'month': month,
    'shift': shift.name,
  };

  /// Also reads the first storage format, which had kinds daily, weekdays and
  /// everyNDays, a skipWeekends flag and an integer `reminder` time.
  factory Task.fromJson(Map<String, dynamic> j) {
    var kindName = j['kind'] as String;
    var weekdays = ((j['weekdays'] as List?) ?? const []).cast<int>().toSet();
    if (kindName == 'weekdays') kindName = 'weekly';
    if (kindName == 'daily' && j['skipWeekends'] == true) {
      kindName = 'weekly';
      weekdays = {...weekDaysSet};
    }
    final legacyReminder = j['reminder'] is int ? j['reminder'] as int : null;
    return Task(
      id: j['id'] as String,
      title: j['title'] as String,
      description: (j['description'] as String?) ?? '',
      kind: RepeatKind.values.byName(kindName),
      startDate: dateOnly(DateTime.parse(j['start'] as String)),
      weekdays: weekdays,
      interval: (j['interval'] as int?) ?? 1,
      timeMinutes: (j['time'] as int?) ?? legacyReminder,
      dayTimes: ((j['dayTimes'] as Map?) ?? const {}).map(
        (k, v) => MapEntry(int.parse(k as String), v as int),
      ),
      reminder: (j['remind'] as bool?) ?? legacyReminder != null,
      hourlyEvery: (j['hourlyEvery'] as int?) ?? 1,
      hourlyStart: j['hourlyStart'] as int?,
      hourlyEnd: j['hourlyEnd'] as int?,
      useTaskableHours: (j['useTaskableHours'] as bool?) ?? false,
      monthDays: ((j['monthDays'] as List?) ?? const []).cast<int>().toSet(),
      month: j['month'] as int?,
      shift: DateShift.values.byName((j['shift'] as String?) ?? 'none'),
    );
  }
}

/// One card on a day's list. Most tasks have one occurrence a day. An hourly
/// task has one per time in its window, each completed on its own, and
/// [minutes] holds that time. Other tasks have a null [minutes].
class Occurrence {
  const Occurrence(this.task, [this.minutes]);
  final Task task;
  final int? minutes;
}

String encodeTasks(List<Task> tasks) =>
    jsonEncode(tasks.map((t) => t.toJson()).toList());

List<Task> decodeTasks(String s) => (jsonDecode(s) as List)
    .map((e) => Task.fromJson(e as Map<String, dynamic>))
    .toList();
