import 'package:material_ui/material_ui.dart';

import '../../models.dart';
import '../../theme.dart';
import 'task_flow.dart';

enum WeeklyPattern { weekDays, weekends, custom }

/// Weekly: pick week days, weekends or custom days.
class WeeklyChoicePage extends StatelessWidget {
  const WeeklyChoicePage({super.key, required this.flow});
  final TaskFlow flow;

  @override
  Widget build(BuildContext context) {
    final options = [
      (WeeklyPattern.weekDays, 'Week days', 'Every day except the weekend.'),
      (WeeklyPattern.weekends, 'Weekends', 'Saturday and Sunday only.'),
      (WeeklyPattern.custom, 'Custom', 'Pick the days of the week yourself.'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Weekly')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (pattern, title, subtitle) in options)
            BrutalCard(
              margin: const EdgeInsets.fromLTRB(0, 0, 4, 16),
              child: ListTile(
                title: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                subtitle: Text(subtitle),
                trailing: const Icon(Icons.arrow_forward, size: 28),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        WeeklyConfigPage(flow: flow, pattern: pattern),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Time and reminder for a weekly task. Custom also picks the days, and can
/// give each day its own time.
class WeeklyConfigPage extends StatefulWidget {
  const WeeklyConfigPage({
    super.key,
    required this.flow,
    required this.pattern,
  });
  final TaskFlow flow;
  final WeeklyPattern pattern;

  @override
  State<WeeklyConfigPage> createState() => _WeeklyConfigPageState();
}

class _WeeklyConfigPageState extends State<WeeklyConfigPage> {
  late final Task? _old = widget.flow.existingOf(RepeatKind.weekly);
  late final Set<int> _days = switch (widget.pattern) {
    WeeklyPattern.weekDays => {...weekDaysSet},
    WeeklyPattern.weekends => {...weekendSet},
    WeeklyPattern.custom => {...?_old?.weekdays},
  };
  late bool _perDay = _old?.dayTimes.isNotEmpty ?? false;
  late int? _time = _old?.timeMinutes;
  late final Map<int, int> _dayTimes = {...?_old?.dayTimes};
  late bool _reminder = _old?.reminder ?? false;

  bool get _custom => widget.pattern == WeeklyPattern.custom;

  bool get _hasTime =>
      _perDay ? _days.any(_dayTimes.containsKey) : _time != null;

  String get _title => switch (widget.pattern) {
    WeeklyPattern.weekDays => 'Week days',
    WeeklyPattern.weekends => 'Weekends',
    WeeklyPattern.custom => 'Custom days',
  };

  @override
  Widget build(BuildContext context) {
    final f = widget.flow;
    return FlowScaffold(
      title: _title,
      buttonLabel: 'Save',
      onPressed: _days.isEmpty
          ? null
          : () => f.finish(
              context,
              Task(
                id: f.id,
                title: f.title,
                description: f.description,
                kind: RepeatKind.weekly,
                startDate: f.startDate,
                weekdays: _days,
                timeMinutes: _perDay ? null : _time,
                dayTimes: _perDay
                    ? {
                        for (final d in _days)
                          if (_dayTimes[d] != null) d: _dayTimes[d]!,
                      }
                    : const {},
                reminder: _reminder && _hasTime,
              ),
            ),
      children: [
        if (_custom) ...[
          Wrap(
            spacing: 6,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(weekdayNames[d - 1].substring(0, 3)),
                  selected: _days.contains(d),
                  onSelected: (v) =>
                      setState(() => v ? _days.add(d) : _days.remove(d)),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Different time for each day'),
            value: _perDay,
            onChanged: (v) => setState(() {
              _perDay = v;
              if (!_hasTime) _reminder = false;
            }),
          ),
        ],
        if (_perDay) ...[
          for (final d in (_days.toList()..sort()))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(weekdayNames[d - 1]),
              subtitle: Text(
                _dayTimes[d] == null ? 'No time' : formatMinutes(_dayTimes[d]!),
              ),
              trailing: _dayTimes[d] == null
                  ? null
                  : IconButton(
                      tooltip: 'Clear time',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _dayTimes.remove(d);
                        if (!_hasTime) _reminder = false;
                      }),
                    ),
              onTap: () async {
                final t = await pickTime(context, _dayTimes[d]);
                if (t != null) setState(() => _dayTimes[d] = t);
              },
            ),
          if (_hasTime)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Remind me'),
              value: _reminder,
              onChanged: (v) => setState(() => _reminder = v),
            ),
        ] else
          TimeOptions(
            time: _time,
            reminder: _reminder,
            onTime: (t) => setState(() => _time = t),
            onReminder: (r) => setState(() => _reminder = r),
            timeLabel: 'Pick an hour for all days',
          ),
      ],
    );
  }
}
