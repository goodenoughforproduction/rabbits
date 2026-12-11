import 'package:material_ui/material_ui.dart';

import '../../models.dart';
import 'task_flow.dart';

/// Once a year on a chosen month and day.
class AnnualPage extends StatefulWidget {
  const AnnualPage({super.key, required this.flow});
  final TaskFlow flow;

  @override
  State<AnnualPage> createState() => _AnnualPageState();
}

class _AnnualPageState extends State<AnnualPage> {
  late final Task? _old = widget.flow.existingOf(RepeatKind.annually);
  late int _month = _old?.month ?? widget.flow.defaultStart.month;
  late int _day = _old?.monthDays.firstOrNull ?? widget.flow.defaultStart.day;
  late int? _time = _old?.timeMinutes;
  late bool _reminder = _old?.reminder ?? false;
  late DateShift _shift = _old?.shift ?? DateShift.none;

  @override
  Widget build(BuildContext context) {
    final f = widget.flow;
    return FlowScaffold(
      title: 'Annually',
      buttonLabel: 'Save',
      onPressed: () => f.finish(
        context,
        Task(
          id: f.id,
          title: f.title,
          description: f.description,
          kind: RepeatKind.annually,
          startDate: f.startDate,
          month: _month,
          monthDays: {_day},
          timeMinutes: _time,
          reminder: _reminder && _time != null,
          shift: _shift,
        ),
      ),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: const Text('Date'),
          subtitle: Text('${monthNames[_month - 1]} $_day'),
          onTap: () async {
            // The year is only there to build a valid calendar. A leap year
            // lets the user pick Feb 29.
            final d = await showDatePicker(
              context: context,
              initialDate: DateTime(2024, _month, _day),
              firstDate: DateTime(2024),
              lastDate: DateTime(2024, 12, 31),
            );
            if (d != null) {
              setState(() {
                _month = d.month;
                _day = d.day;
              });
            }
          },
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
