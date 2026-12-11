import 'package:material_ui/material_ui.dart';

import '../../models.dart';
import 'task_flow.dart';

/// Every day, optionally at a set hour with a reminder.
class DailyPage extends StatefulWidget {
  const DailyPage({super.key, required this.flow});
  final TaskFlow flow;

  @override
  State<DailyPage> createState() => _DailyPageState();
}

class _DailyPageState extends State<DailyPage> {
  late final Task? _old = widget.flow.existingOf(RepeatKind.daily);
  late int? _time = _old?.timeMinutes;
  late bool _reminder = _old?.reminder ?? false;

  @override
  Widget build(BuildContext context) {
    final f = widget.flow;
    return FlowScaffold(
      title: 'Daily',
      buttonLabel: 'Save',
      onPressed: () => f.finish(
        context,
        Task(
          id: f.id,
          title: f.title,
          description: f.description,
          kind: RepeatKind.daily,
          startDate: f.startDate,
          timeMinutes: _time,
          reminder: _reminder && _time != null,
        ),
      ),
      children: [
        const Text('This task is due every day.'),
        TimeOptions(
          time: _time,
          reminder: _reminder,
          onTime: (t) => setState(() => _time = t),
          onReminder: (r) => setState(() => _reminder = r),
          timeLabel: 'Pick an hour',
        ),
      ],
    );
  }
}
