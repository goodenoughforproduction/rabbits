import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import 'models.dart';
import 'store.dart';

const _provider = 'PendingTasksWidget';
const _slots = 7;

bool get _supported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// Pushes the pending tasks of the next [_slots] days to the Android home
/// screen widget, then refreshes it. Each day gets its own slot so the widget
/// can switch to the new day at midnight without the app running.
///
/// Slot format: the date (yyyy-MM-dd) on the first line, then one task title
/// per line. See PendingTasksWidget.kt.
Future<void> syncHomeWidget(TaskStore store) async {
  if (!_supported) return;
  try {
    final now = DateTime.now();
    for (var i = 0; i < _slots; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      final pending = store
          .occurrencesOn(day)
          .where((o) => !store.isDone(o.task, day, o.minutes))
          .map(
            (o) => [
              if (o.minutes != null) formatMinutes(o.minutes!),
              o.task.title,
            ].join(' ').replaceAll('\n', ' '),
          );
      await HomeWidget.saveWidgetData<String>(
        'pending_$i',
        [dayKey(day), ...pending].join('\n'),
      );
    }
    await HomeWidget.updateWidget(androidName: _provider);
    // Refresh just after each coming midnight so the day rolls over.
    await HomeWidget.scheduleWidgetUpdates([
      for (var i = 1; i <= _slots; i++)
        DateTime(now.year, now.month, now.day + i, 0, 1),
    ], androidName: _provider);
  } catch (e) {
    debugPrint('home widget sync failed: $e');
  }
}
