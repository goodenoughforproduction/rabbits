import 'package:material_ui/material_ui.dart';

import '../../models.dart';
import '../../reminders.dart';
import '../../store.dart';
import '../../theme.dart';

/// State shared by the pages of the new/edit task flow:
/// details -> frequency -> schedule page(s).
class TaskFlow {
  TaskFlow({
    required this.store,
    required this.reminders,
    required this.defaultStart,
    this.existing,
  }) : title = existing?.title ?? '',
       description = existing?.description ?? '',
       id = existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString();

  final TaskStore store;
  final Reminders reminders;

  /// The day shown when the user pressed "New task".
  final DateTime defaultStart;

  /// The task being edited, or null for a new one.
  final Task? existing;

  final String id;
  String title;
  String description;

  /// Day a recurring task starts. An edited task keeps its start.
  DateTime get startDate => existing?.startDate ?? defaultStart;

  /// The existing task if it has schedule kind [kind]. Pages use it to
  /// prefill their fields.
  Task? existingOf(RepeatKind kind) => existing?.kind == kind ? existing : null;

  /// Saves [task] and returns to the first screen.
  Future<void> finish(BuildContext context, Task task) async {
    final nav = Navigator.of(context);
    if (task.reminder) await reminders.requestPermissions();
    await store.save(task);
    nav.popUntil((route) => route.isFirst);
  }
}

/// Page frame for the flow: a scrolling body and a button pinned at the
/// bottom. The button is disabled when [onPressed] is null.
class FlowScaffold extends StatelessWidget {
  const FlowScaffold({
    super.key,
    required this.title,
    required this.children,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String title;
  final List<Widget> children;
  final String buttonLabel;
  final VoidCallback? onPressed;

  Widget _shadowIfEnabled(Widget button) =>
      onPressed == null ? button : BrutalShadow(child: button);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: children,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: _shadowIfEnabled(
                  FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<int?> pickTime(BuildContext context, int? initial) async {
  final m = initial ?? 9 * 60;
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
  );
  return t == null ? null : t.hour * 60 + t.minute;
}

/// "Set a time" switch, the time, and a reminder switch that needs a time.
class TimeOptions extends StatelessWidget {
  const TimeOptions({
    super.key,
    required this.time,
    required this.reminder,
    required this.onTime,
    required this.onReminder,
    this.timeLabel = 'Set a time',
  });

  final int? time;
  final bool reminder;
  final ValueChanged<int?> onTime;
  final ValueChanged<bool> onReminder;
  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(timeLabel),
          value: time != null,
          onChanged: (on) async {
            if (!on) {
              onTime(null);
              onReminder(false);
              return;
            }
            final t = await pickTime(context, null);
            if (t != null) onTime(t);
          },
        ),
        if (time != null) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule),
            title: Text(formatMinutes(time!)),
            onTap: () async {
              final t = await pickTime(context, time);
              if (t != null) onTime(t);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Remind me'),
            value: reminder,
            onChanged: onReminder,
          ),
        ],
      ],
    );
  }
}

/// Switch to move a monthly or annual task off weekends, before or after.
class ShiftOptions extends StatelessWidget {
  const ShiftOptions({super.key, required this.shift, required this.onChanged});

  final DateShift shift;
  final ValueChanged<DateShift> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Shift off weekends'),
          subtitle: const Text(
            'Useful for bills. Holidays are not covered yet.',
          ),
          value: shift != DateShift.none,
          onChanged: (on) => onChanged(on ? DateShift.before : DateShift.none),
        ),
        if (shift != DateShift.none)
          SegmentedButton<DateShift>(
            segments: const [
              ButtonSegment(
                value: DateShift.before,
                label: Text('Move before'),
              ),
              ButtonSegment(value: DateShift.after, label: Text('Move after')),
            ],
            selected: {shift},
            onSelectionChanged: (s) => onChanged(s.first),
          ),
      ],
    );
  }
}
