import 'package:material_ui/material_ui.dart';

import '../../models.dart';
import 'task_flow.dart';

/// Every day, every N hours inside a window. The window is either custom or
/// the "Taskable hours" from settings.
class HourlyPage extends StatefulWidget {
  const HourlyPage({super.key, required this.flow});
  final TaskFlow flow;

  @override
  State<HourlyPage> createState() => _HourlyPageState();
}

class _HourlyPageState extends State<HourlyPage> {
  late final Task? _old = widget.flow.existingOf(RepeatKind.hourly);
  late int _every = _old?.hourlyEvery ?? 1;
  late bool _useTaskable = _old?.useTaskableHours ?? true;
  late int _start = _old?.hourlyStart ?? 10 * 60;
  late int _end = _old?.hourlyEnd ?? 17 * 60;
  late bool _reminder = _old?.reminder ?? false;

  bool get _valid => _useTaskable || _end > _start;

  @override
  Widget build(BuildContext context) {
    final f = widget.flow;
    final store = f.store;
    final start = _useTaskable ? store.taskableStart : _start;
    final end = _useTaskable ? store.taskableEnd : _end;
    return FlowScaffold(
      title: 'Hourly',
      buttonLabel: 'Save',
      onPressed: _valid
          ? () => f.finish(
              context,
              Task(
                id: f.id,
                title: f.title,
                description: f.description,
                kind: RepeatKind.hourly,
                startDate: f.startDate,
                hourlyEvery: _every,
                hourlyStart: _start,
                hourlyEnd: _end,
                useTaskableHours: _useTaskable,
                reminder: _reminder,
              ),
            )
          : null,
      children: [
        Row(
          children: [
            const Text('Every'),
            IconButton(
              icon: const Icon(Icons.remove),
              onPressed: _every > 1 ? () => setState(() => _every--) : null,
            ),
            Text('$_every'),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: _every < 12 ? () => setState(() => _every++) : null,
            ),
            Text(_every == 1 ? 'hour' : 'hours'),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Use taskable hours'),
          subtitle: Text(
            '${formatMinutes(store.taskableStart)} to '
            '${formatMinutes(store.taskableEnd)}, from settings',
          ),
          value: _useTaskable,
          onChanged: (v) => setState(() => _useTaskable = v),
        ),
        if (!_useTaskable) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.wb_sunny_outlined),
            title: const Text('Starts'),
            subtitle: Text(formatMinutes(_start)),
            onTap: () async {
              final t = await pickTime(context, _start);
              if (t != null) setState(() => _start = t);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.nights_stay_outlined),
            title: const Text('Ends'),
            subtitle: Text(
              formatMinutes(_end),
              style: _valid
                  ? null
                  : TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            onTap: () async {
              final t = await pickTime(context, _end);
              if (t != null) setState(() => _end = t);
            },
          ),
          if (!_valid)
            Text(
              'The end must be after the start.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Remind me every time'),
          subtitle: Text(
            'Between ${formatMinutes(start)} and ${formatMinutes(end)}',
          ),
          value: _reminder,
          onChanged: (v) => setState(() => _reminder = v),
        ),
      ],
    );
  }
}
