import 'dart:convert';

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

enum RepeatKind { daily, weekdays, everyNDays }

class Task {
  Task({
    required this.id,
    required this.title,
    required this.kind,
    required this.startDate,
    this.weekdays = const {},
    this.interval = 1,
    this.skipWeekends = false,
  });

  final String id;
  final String title;
  final RepeatKind kind;

  /// First day the task applies. Earlier days never list it.
  final DateTime startDate;

  /// DateTime.monday..DateTime.sunday. Used when [kind] is weekdays.
  final Set<int> weekdays;

  /// Used when [kind] is everyNDays, counted from [startDate].
  final int interval;

  /// Never occurs on Saturday or Sunday. Ignored when [kind] is weekdays.
  final bool skipWeekends;

  bool occursOn(DateTime day) {
    final d = dateOnly(day);
    final delta = daysBetween(startDate, d);
    if (delta < 0) return false;
    if (skipWeekends &&
        kind != RepeatKind.weekdays &&
        d.weekday >= DateTime.saturday) {
      return false;
    }
    switch (kind) {
      case RepeatKind.daily:
        return true;
      case RepeatKind.weekdays:
        return weekdays.contains(d.weekday);
      case RepeatKind.everyNDays:
        return delta % interval == 0;
    }
  }

  String get repeatLabel {
    final base = _baseLabel;
    return skipWeekends && kind != RepeatKind.weekdays
        ? '$base, skip weekends'
        : base;
  }

  String get _baseLabel {
    switch (kind) {
      case RepeatKind.daily:
        return 'Every day';
      case RepeatKind.weekdays:
        const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final days = weekdays.toList()..sort();
        return days.map((d) => names[d - 1]).join(', ');
      case RepeatKind.everyNDays:
        return interval == 1 ? 'Every day' : 'Every $interval days';
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'kind': kind.name,
    'start': dayKey(startDate),
    'weekdays': weekdays.toList(),
    'interval': interval,
    'skipWeekends': skipWeekends,
  };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
    id: j['id'] as String,
    title: j['title'] as String,
    kind: RepeatKind.values.byName(j['kind'] as String),
    startDate: dateOnly(DateTime.parse(j['start'] as String)),
    weekdays: ((j['weekdays'] as List?) ?? const []).cast<int>().toSet(),
    interval: (j['interval'] as int?) ?? 1,
    skipWeekends: (j['skipWeekends'] as bool?) ?? false,
  );
}

String encodeTasks(List<Task> tasks) =>
    jsonEncode(tasks.map((t) => t.toJson()).toList());

List<Task> decodeTasks(String s) => (jsonDecode(s) as List)
    .map((e) => Task.fromJson(e as Map<String, dynamic>))
    .toList();
