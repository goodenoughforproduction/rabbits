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

  /// Completion entry for [taskId] on [day]. Shared with the background
  /// notification handler, which writes to preferences directly.
  static String completionKey(String taskId, String day) => '$taskId|$day';

  final SharedPreferences _prefs;
  List<Task> tasks = [];
  Set<String> _done = {};

  /// Re-reads preferences, picking up changes made by the background
  /// notification handler.
  Future<void> reload() async {
    await _prefs.reload();
    _load();
    notifyListeners();
  }

  List<Task> tasksOn(DateTime day) =>
      tasks.where((t) => t.occursOn(day)).toList();

  bool isDoneKey(String key) => _done.contains(key);

  bool isDone(Task t, DateTime day) =>
      _done.contains(completionKey(t.id, dayKey(day)));

  Future<void> setDone(Task t, DateTime day, bool value) async {
    final key = completionKey(t.id, dayKey(day));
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
