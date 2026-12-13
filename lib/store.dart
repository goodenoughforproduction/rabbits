import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Holds tasks and completions in memory and persists them on-device.
class TaskStore extends ChangeNotifier {
  TaskStore(this._prefs) {
    _load();
  }

  void _load() {
    final raw = _prefs.getString(_tasksKey);
    try {
      tasks = raw == null ? [] : decodeTasks(raw);
    } catch (_) {
      tasks = [];
    }
    _done = (_prefs.getStringList(doneKey) ?? const []).toSet();
  }

  static const _tasksKey = 'tasks';
  static const doneKey = 'completions';
  static const _taskableStartKey = 'taskableStart';
  static const _taskableEndKey = 'taskableEnd';
  static const _themeModeKey = 'themeMode';
  static const _navAtBottomKey = 'navAtBottom';

  /// Completion entry for [taskId] on [day]. Shared with the background
  /// notification handler, which writes to preferences directly.
  static String completionKey(String taskId, String day, [int? minutes]) =>
      minutes == null ? '$taskId|$day' : '$taskId|$day@$minutes';

  final SharedPreferences _prefs;
  List<Task> tasks = [];

  /// Light, dark, or follow the system. Kept apart from the store's own
  /// notifications so changing it rebuilds only the app, and a task toggle
  /// does not.
  late final ValueNotifier<ThemeMode> themeMode = ValueNotifier(
    ThemeMode.values.asNameMap()[_prefs.getString(_themeModeKey)] ??
        ThemeMode.system,
  );

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    await _prefs.setString(_themeModeKey, mode.name);
  }

  /// Whether the Settings, Tasks and New task buttons sit in a floating
  /// bottom bar instead of the top app bar.
  late final ValueNotifier<bool> navAtBottom = ValueNotifier(
    _prefs.getBool(_navAtBottomKey) ?? true,
  );

  Future<void> setNavAtBottom(bool value) async {
    navAtBottom.value = value;
    await _prefs.setBool(_navAtBottomKey, value);
  }

  /// Hours in which tasks can be done, as minutes after midnight. Hourly
  /// tasks can use this window. Defaults to 09:00-17:00.
  int get taskableStart => _prefs.getInt(_taskableStartKey) ?? 9 * 60;
  int get taskableEnd => _prefs.getInt(_taskableEndKey) ?? 17 * 60;

  Future<void> setTaskableHours(int start, int end) async {
    await _prefs.setInt(_taskableStartKey, start);
    await _prefs.setInt(_taskableEndKey, end);
    notifyListeners();
  }

  Set<String> _done = {};

  /// Re-reads preferences, picking up changes made by the background
  /// notification handler.
  Future<void> reload() async {
    await _prefs.reload();
    _load();
    notifyListeners();
  }

  /// Tasks due on [day], earliest time first. Untimed tasks come last.
  /// Ties keep creation order (List.sort is not stable, so ties use the index).
  List<Task> tasksOn(DateTime day) {
    final due = [
      for (var i = 0; i < tasks.length; i++)
        if (tasks[i].occursOn(day)) (i, tasks[i]),
    ];
    int key(Task t) => t.sortKey(day, taskableStart, taskableEnd);
    due.sort((a, b) {
      final c = key(a.$2).compareTo(key(b.$2));
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return [for (final e in due) e.$2];
  }

  bool isDoneKey(String key) => _done.contains(key);

  /// Cards for [day]: [tasksOn] with each hourly task split into one
  /// occurrence per hour. Ordered by time, untimed last, ties by creation.
  List<Occurrence> occurrencesOn(DateTime day) {
    final list = <(int, int, Occurrence)>[]; // (time, task index, occurrence)
    for (var i = 0; i < tasks.length; i++) {
      final t = tasks[i];
      if (!t.occursOn(day)) continue;
      final times = t.kind == RepeatKind.hourly
          ? t.hourlyTimes(taskableStart, taskableEnd)
          : const <int>[];
      if (times.isEmpty) {
        list.add((
          t.sortKey(day, taskableStart, taskableEnd),
          i,
          Occurrence(t),
        ));
      } else {
        for (final m in times) {
          list.add((m, i, Occurrence(t, m)));
        }
      }
    }
    list.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      return c != 0 ? c : a.$2.compareTo(b.$2);
    });
    return [for (final e in list) e.$3];
  }

  /// [minutes] selects one occurrence of an hourly task.
  bool isDone(Task t, DateTime day, [int? minutes]) =>
      _done.contains(completionKey(t.id, dayKey(day), minutes));

  Future<void> setDone(Task t, DateTime day, bool value, [int? minutes]) async {
    final key = completionKey(t.id, dayKey(day), minutes);
    value ? _done.add(key) : _done.remove(key);
    notifyListeners();
    await _prefs.setStringList(doneKey, _done.toList());
  }

  Future<void> save(Task task) async {
    final i = tasks.indexWhere((t) => t.id == task.id);
    i >= 0 ? tasks[i] = task : tasks.add(task);
    notifyListeners();
    await _prefs.setString(_tasksKey, encodeTasks(tasks));
  }

  Future<void> remove(Task task) async {
    tasks.removeWhere((t) => t.id == task.id);
    _done.removeWhere((k) => k.startsWith('${task.id}|'));
    notifyListeners();
    await _prefs.setString(_tasksKey, encodeTasks(tasks));
    await _prefs.setStringList(doneKey, _done.toList());
  }
}
