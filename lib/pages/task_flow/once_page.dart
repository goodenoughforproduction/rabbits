import 'package:material_ui/material_ui.dart';

import '../../models.dart';
import 'task_flow.dart';

/// Done once on a chosen day, optionally at a set hour with a reminder.
class OncePage extends StatefulWidget {
  const OncePage({super.key, required this.flow});
  final TaskFlow flow;

  @override
  State<OncePage> createState() => _OncePageState();
}

class _OncePageState extends State<OncePage> {
  late final Task? _old = widget.flow.existingOf(RepeatKind.once);
  late DateTime _date = _old?.startDate ?? widget.flow.defaultStart;
  late int? _time = _old?.timeMinutes;
  late bool _reminder = _old?.reminder ?? false;

  @override
  Widget build(BuildContext context) {
    final f = widget.flow;
    return FlowScaffold(
      title: 'Once',
      buttonLabel: 'Save',
      onPressed: () => f.finish(
        context,
        Task(
          id: f.id,
          title: f.title,
          description: f.description,
          kind: RepeatKind.once,
          startDate: _date,
          timeMinutes: _time,
          reminder: _reminder && _time != null,
        ),
      ),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: const Text('Day'),
          subtitle: Text(
            '${monthNames[_date.month - 1]} ${_date.day}, ${_date.year}',
          ),
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _date,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (d != null) setState(() => _date = dateOnly(d));
          },
        ),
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
