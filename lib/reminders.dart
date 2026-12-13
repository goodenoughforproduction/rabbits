// Reminder notifications: execution order
//
// Startup (main.dart)
//  1. main() builds TaskStore and Reminders, runs the app, then calls
//     Reminders.init(store).
//  2. init() loads the time zone database, sets the local zone, and
//     initializes the notification plugin with two callbacks:
//     - onDidReceiveNotificationResponse: runs in the app isolate while the
//       app is alive. It calls _handleResponse with the store.
//     - onDidReceiveBackgroundNotificationResponse: runs
//       reminderBackgroundHandler in a background isolate when the app is not
//       running. It calls _handleResponse without a store.
//  3. init() subscribes sync() to the store, then calls sync() once.
//
// Scheduling (sync -> _syncOnce)
//  4. sync() runs whenever the store changes: a task is saved or deleted, a
//     task is checked or unchecked, or the store reloads when the app
//     resumes. Calls that overlap are merged into one extra pass.
//  5. _syncOnce() cancels every pending regular reminder, plus any pending
//     snooze whose task is done or deleted. Snoozes of open tasks are kept.
//  6. It then walks the next _horizonDays days, collects each occurrence
//     that has a reminder time, is in the future and is not done, sorts them
//     by time, and schedules the first _maxScheduled. Each one uses the id
//     from _idFor and a JSON payload with the task id, day and title.
//
// Editor (main.dart)
//  7. Saving a task that has a reminder calls requestPermissions() first.
//     That asks for the notification permission and, if needed, exact alarms.
//
// When a reminder fires
//  8. Android shows the notification with two buttons, "Remind me later" and
//     "Mark as done". Pressing either dismisses it and calls the callback
//     from step 2 that matches the app state. Both end up in _handleResponse.
//  9. "Mark as done": adds the completion for that task and day. It goes
//     through store.setDone when a store is available, or writes to
//     SharedPreferences directly in the background isolate. Then it cancels
//     the pending snooze for that occurrence. In the app isolate, the store
//     change triggers sync() (step 4).
// 10. "Remind me later": schedules the same notification again after
//     _snoozeDelay, with an id that has _snoozeBit set so that sync() does
//     not cancel it.
// 11. When the app is next resumed, the store reloads from SharedPreferences,
//     which picks up completions made by the background isolate.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'home_screen_widget.dart';
import 'models.dart';
import 'store.dart';

const _doneAction = 'done';
const _snoozeAction = 'snooze';
const _snoozeDelay = Duration(minutes: 5);

/// Ids below this bit are regular reminders. Ids with the bit set are snoozes.
/// Regular reminders are rebuilt on every [Reminders.sync]. Snoozes survive it.
const _snoozeBit = 0x40000000;

/// How far ahead reminders are scheduled, and a cap on how many alarms the app
/// holds at once (Android limits alarms per app).
const _horizonDays = 14;
const _maxScheduled = 200;

const _details = NotificationDetails(
  android: AndroidNotificationDetails(
    'reminders',
    'Task reminders',
    channelDescription: 'Reminders for recurring tasks',
    importance: Importance.high,
    priority: Priority.high,
    actions: [
      AndroidNotificationAction(_snoozeAction, 'Remind me later'),
      AndroidNotificationAction(_doneAction, 'Mark as done'),
    ],
  ),
);

/// Stable 30-bit id for a task occurrence. Dart's String.hashCode is not
/// guaranteed stable across runs, so this uses FNV-1a.
int _idFor(String taskId, String day) {
  var h = 0x811c9dc5;
  for (final c in '$taskId|$day'.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h & 0x3fffffff;
}

/// [minutes] is the reminder time of day. A task can notify several times a
/// day (hourly tasks), so it is part of the id and the payload.
String _payload(Task t, String day, int minutes) => jsonEncode({
  't': t.id,
  'd': day,
  'm': minutes,
  'h': t.kind == RepeatKind.hourly,
  'n': t.title,
  'b': t.description,
});

int _idForOccurrence(String taskId, String day, int minutes) =>
    _idFor(taskId, '$day@$minutes');

Future<AndroidScheduleMode> _scheduleMode(
  FlutterLocalNotificationsPlugin plugin,
) async {
  final android = plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  final exact = await android?.canScheduleExactNotifications() ?? false;
  return exact
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;
}

/// Handles a tap on a notification action. Runs in the app isolate when the
/// app is alive and in a background isolate otherwise. [store] is null in the
/// background isolate, so it writes to preferences directly.
Future<void> _handleResponse(NotificationResponse r, TaskStore? store) async {
  final action = r.actionId;
  final raw = r.payload;
  if (raw == null || (action != _doneAction && action != _snoozeAction)) {
    return;
  }
  final data = jsonDecode(raw) as Map<String, dynamic>;
  final taskId = data['t'] as String;
  final day = data['d'] as String;
  final plugin = FlutterLocalNotificationsPlugin();
  final id = _idForOccurrence(taskId, day, (data['m'] as int?) ?? 0);
  // Hourly occurrences are completed per hour.
  final slot = data['h'] == true ? data['m'] as int? : null;

  if (action == _doneAction) {
    if (store != null) {
      final task = store.tasks.where((t) => t.id == taskId).firstOrNull;
      if (task != null) {
        await store.setDone(task, DateTime.parse(day), true, slot);
      }
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final done = (prefs.getStringList(TaskStore.doneKey) ?? []).toSet()
        ..add(TaskStore.completionKey(taskId, day, slot));
      await prefs.setStringList(TaskStore.doneKey, done.toList());
      await syncHomeWidget(TaskStore(prefs));
    }
    // The shown notification is dismissed by the action itself. This clears
    // any pending snooze of the same occurrence.
    await plugin.cancel(id: id | _snoozeBit);
    return;
  }

  // The shown notification is dismissed by the action itself.
  await plugin.zonedSchedule(
    id: id | _snoozeBit,
    scheduledDate: tz.TZDateTime.now(tz.UTC).add(_snoozeDelay),
    notificationDetails: _details,
    androidScheduleMode: await _scheduleMode(plugin),
    title: data['n'] as String?,
    body: (data['b'] as String?)?.isNotEmpty == true
        ? data['b'] as String
        : 'Reminder',
    payload: raw,
  );
}

@pragma('vm:entry-point')
Future<void> reminderBackgroundHandler(NotificationResponse r) async {
  try {
    await _handleResponse(r, null);
  } catch (e) {
    debugPrint('reminder action failed: $e');
  }
}

/// Schedules local notifications for tasks that have a reminder time.
/// Only Android is supported. Elsewhere every method does nothing.
class Reminders {
  Reminders();

  /// A reminders instance that does nothing. Used in tests and on platforms
  /// without support.
  Reminders.disabled() : supported = false;

  bool supported = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _syncing = false;
  bool _again = false;

  Future<void> init(TaskStore store) async {
    if (!supported) return;
    try {
      tzdata.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notification'),
        ),
        onDidReceiveNotificationResponse: (r) async {
          try {
            await _handleResponse(r, store);
          } catch (e) {
            debugPrint('reminder action failed: $e');
          }
        },
        onDidReceiveBackgroundNotificationResponse: reminderBackgroundHandler,
      );
      store.addListener(() => sync(store));
      await sync(store);
    } catch (e) {
      supported = false;
      debugPrint('reminders unavailable: $e');
    }
  }

  /// Asks for the notification permission and, if needed, exact alarms.
  /// Returns false if notifications are not allowed.
  Future<bool> requestPermissions() async {
    if (!supported) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final allowed = await android?.requestNotificationsPermission() ?? false;
    if (allowed && !(await android?.canScheduleExactNotifications() ?? true)) {
      await android?.requestExactAlarmsPermission();
    }
    return allowed;
  }

  /// Rebuilds scheduled reminders from the store. Concurrent calls are merged.
  Future<void> sync(TaskStore store) async {
    if (!supported) return;
    if (_syncing) {
      _again = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _again = false;
        await _syncOnce(store);
      } while (_again);
    } catch (e) {
      debugPrint('reminder sync failed: $e');
    } finally {
      _syncing = false;
    }
  }

  Future<void> _syncOnce(TaskStore store) async {
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (p.id & _snoozeBit == 0 || _obsolete(store, p.payload)) {
        await _plugin.cancel(id: p.id);
      }
    }

    final now = tz.TZDateTime.now(tz.local);
    final due = <(tz.TZDateTime, Task, String, int)>[];
    for (var i = 0; i <= _horizonDays; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      final key = dayKey(day);
      for (final t in store.tasksOn(day)) {
        for (final m in t.reminderTimes(
          day,
          store.taskableStart,
          store.taskableEnd,
        )) {
          // Hourly tasks are completed once per hour.
          final slot = t.kind == RepeatKind.hourly ? m : null;
          if (store.isDone(t, day, slot)) continue;
          final at = tz.TZDateTime(
            tz.local,
            day.year,
            day.month,
            day.day,
            m ~/ 60,
            m % 60,
          );
          if (at.isAfter(now)) due.add((at, t, key, m));
        }
      }
    }
    due.sort((a, b) => a.$1.compareTo(b.$1));

    final mode = await _scheduleMode(_plugin);
    for (final (at, t, key, m) in due.take(_maxScheduled)) {
      await _plugin.zonedSchedule(
        id: _idForOccurrence(t.id, key, m),
        scheduledDate: at,
        notificationDetails: _details,
        androidScheduleMode: mode,
        title: t.title,
        body: t.description.isEmpty ? 'Reminder' : t.description,
        payload: _payload(t, key, m),
      );
    }
  }

  /// A pending snooze is obsolete once its task is done or deleted.
  bool _obsolete(TaskStore store, String? payload) {
    if (payload == null) return false;
    final d = jsonDecode(payload) as Map<String, dynamic>;
    return !store.tasks.any((t) => t.id == d['t']) ||
        store.isDoneKey(
          TaskStore.completionKey(
            d['t'],
            d['d'],
            d['h'] == true ? d['m'] as int? : null,
          ),
        );
  }
}
