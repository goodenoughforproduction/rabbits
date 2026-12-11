import 'package:material_ui/material_ui.dart';

import '../../models.dart';
import 'task_flow.dart';

/// Monthly on one day ([multiple] false) or on several days of the month.
/// A day that a month lacks, such as the 31st, falls on that month's last day.
class MonthlyPage extends StatefulWidget {
  const MonthlyPage({super.key, required this.flow, required this.multiple});
  final TaskFlow flow;
  final bool multiple;

  @override
  State<MonthlyPage> createState() => _MonthlyPageState();
}

class _MonthlyPageState extends State<MonthlyPage> {
  late final Task? _old = widget.flow.existingOf(
    widget.multiple ? RepeatKind.monthlyDays : RepeatKind.monthly,
  );
  late final Set<int> _days = {...?_old?.monthDays};
  late int? _time = _old?.timeMinutes;
  late bool _reminder = _old?.reminder ?? false;
  late DateShift _shift = _old?.shift ?? DateShift.none;

  @override
  Widget build(BuildContext context) {
    final f = widget.flow;
    return FlowScaffold(
      title: widget.multiple ? 'Monthly, several days' : 'Monthly',
      buttonLabel: 'Save',
      onPressed: _days.isEmpty
          ? null
          : () => f.finish(
              context,
              Task(
                id: f.id,
                title: f.title,
                description: f.description,
                kind: widget.multiple
                    ? RepeatKind.monthlyDays
                    : RepeatKind.monthly,
                startDate: f.startDate,
                monthDays: _days,
                timeMinutes: _time,
                reminder: _reminder && _time != null,
                shift: _shift,
              ),
            ),
      children: [
        Text(
          widget.multiple ? 'Days of the month' : 'Day of the month',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var d = 1; d <= 31; d++)
              FilterChip(
                label: Text('$d'),
                selected: _days.contains(d),
                onSelected: (v) => setState(() {
                  if (!widget.multiple) _days.clear();
                  v ? _days.add(d) : _days.remove(d);
                }),
              ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'In shorter months, days past the end fall on the last day.',
        ),
        TimeOptions(
          time: _time,
          reminder: _reminder,
          onTime: (t) => setState(() => _time = t),
          onReminder: (r) => setState(() => _reminder = r),
          timeLabel: 'Pick an hour',
        ),
        ShiftOptions(
          shift: _shift,
          onChanged: (s) => setState(() => _shift = s),
        ),
      ],
    );
  }
}
