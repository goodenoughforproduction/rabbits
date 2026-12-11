import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_screen_widget.dart';
import 'models.dart';
import 'reminders.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = TaskStore(prefs);
  final reminders = Reminders();
  runApp(RabbitsApp(store: store, reminders: reminders));
  store.addListener(() => syncHomeWidget(store));
  syncHomeWidget(store);
  // After the first frame so a slow notification setup can't delay startup.
  await reminders.init(store);
}

class RabbitsApp extends StatelessWidget {
  const RabbitsApp({super.key, required this.store, required this.reminders});
  final TaskStore store;
  final Reminders reminders;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Rabbits',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: DayPager(store: store, reminders: reminders),
    );
  }
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String _title(int offset, DateTime d) {
  final label = switch (offset) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ => _weekdayNames[d.weekday - 1],
  };
  return '$label, ${_months[d.month - 1]} ${d.day}';
}

/// Pages are days. Page [_origin] is today.
/// Swiping left goes forward a day, swiping right goes back.
class DayPager extends StatefulWidget {
  const DayPager({super.key, required this.store, required this.reminders});
  final TaskStore store;
  final Reminders reminders;

  @override
  State<DayPager> createState() => _DayPagerState();
}

class _DayPagerState extends State<DayPager> with WidgetsBindingObserver {
  static const _origin = 10000;
  late DateTime _today = dateOnly(DateTime.now());
  late final PageController _controller = PageController(initialPage: _origin);
  int _page = _origin;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-anchor "today" if the app was resumed on a later date.
    if (state == AppLifecycleState.resumed) {
      // Notification actions may have marked tasks done while we were away.
      widget.store.reload();
      final now = dateOnly(DateTime.now());
      if (now != _today) setState(() => _today = now);
    }
  }

  DateTime _dayFor(int page) =>
      DateTime(_today.year, _today.month, _today.day + (page - _origin));

  Future<void> _edit([Task? task]) async {
    final result = await Navigator.of(context).push<Task>(
      MaterialPageRoute(
        builder: (_) => TaskEditor(
          task: task,
          defaultStart: _dayFor(_page),
          reminders: widget.reminders,
        ),
      ),
    );
    if (result != null) await widget.store.save(result);
  }

  @override
  Widget build(BuildContext context) {
    final offset = _page - _origin;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(_title(offset, _dayFor(_page))),
        actions: [
          if (offset != 0)
            IconButton(
              tooltip: 'Back to today',
              icon: const Icon(Icons.today),
              onPressed: () => _controller.animateToPage(
                _origin,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              ),
            ),
          IconButton(
            tooltip: 'Manage tasks',
            icon: const Icon(Icons.list_alt),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ManageTasks(store: widget.store, onEdit: _edit),
              ),
            ),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        onPageChanged: (p) => setState(() => _page = p),
        itemBuilder: (context, page) =>
            DayList(store: widget.store, day: _dayFor(page)),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New task',
        onPressed: _edit,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class DayList extends StatelessWidget {
  const DayList({super.key, required this.store, required this.day});
  final TaskStore store;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final tasks = store.tasksOn(day);
        // Only today's tasks can be checked or unchecked.
        final editable = day == dateOnly(DateTime.now());
        if (tasks.isEmpty) {
          return const Center(child: Text('Nothing scheduled'));
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [
            for (final t in tasks)
              CheckboxListTile(
                key: ValueKey('${t.id}|${dayKey(day)}'),
                value: store.isDone(t, day),
                onChanged: editable
                    ? (v) => store.setDone(t, day, v ?? false)
                    : null,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  t.title,
                  style: store.isDone(t, day)
                      ? const TextStyle(decoration: TextDecoration.lineThrough)
                      : null,
                ),
                subtitle: Text(t.repeatLabel),
              ),
          ],
        );
      },
    );
  }
}

class ManageTasks extends StatelessWidget {
  const ManageTasks({super.key, required this.store, required this.onEdit});
  final TaskStore store;
  final Future<void> Function([Task? task]) onEdit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recurring tasks')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.tasks.isEmpty) {
            return const Center(child: Text('No tasks yet'));
          }
          return ListView(
            children: [
              for (final t in store.tasks)
                ListTile(
                  title: Text(t.title),
                  subtitle: Text(t.repeatLabel),
                  onTap: () => onEdit(t),
                  trailing: IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('Delete "${t.title}"?'),
                          content: const Text('Its history is removed too.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) await store.remove(t);
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class TaskEditor extends StatefulWidget {
  const TaskEditor({
    super.key,
    this.task,
    required this.defaultStart,
    required this.reminders,
  });
  final Task? task;
  final DateTime defaultStart;
  final Reminders reminders;

  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late RepeatKind _kind = widget.task?.kind ?? RepeatKind.daily;
  late final Set<int> _weekdays = {...?widget.task?.weekdays};
  late int _interval = widget.task?.interval ?? 2;
  late bool _skipWeekends = widget.task?.skipWeekends ?? false;
  late int? _reminder = widget.task?.reminderMinutes;
  late DateTime _start = widget.task?.startDate ?? widget.defaultStart;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  bool get _valid =>
      _title.text.trim().isNotEmpty &&
      (_kind != RepeatKind.weekdays || _weekdays.isNotEmpty);

  Future<void> _submit() async {
    if (_reminder != null) await widget.reminders.requestPermissions();
    if (!mounted) return;
    Navigator.of(context).pop(
      Task(
        id: widget.task?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        title: _title.text.trim(),
        kind: _kind,
        startDate: _start,
        weekdays: _kind == RepeatKind.weekdays ? _weekdays : const {},
        interval: _kind == RepeatKind.everyNDays ? _interval : 1,
        skipWeekends: _kind != RepeatKind.weekdays && _skipWeekends,
        reminderMinutes: _reminder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const short = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.task == null ? 'New task' : 'Edit task'),
        actions: [
          TextButton(
            onPressed: _valid ? _submit : null,
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _title,
            autofocus: widget.task == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Task'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 24),
          SegmentedButton<RepeatKind>(
            segments: const [
              ButtonSegment(value: RepeatKind.daily, label: Text('Daily')),
              ButtonSegment(
                value: RepeatKind.weekdays,
                label: Text('Weekdays'),
              ),
              ButtonSegment(
                value: RepeatKind.everyNDays,
                label: Text('Every N'),
              ),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 16),
          if (_kind == RepeatKind.weekdays)
            Wrap(
              spacing: 6,
              children: [
                for (var d = 1; d <= 7; d++)
                  FilterChip(
                    label: Text(short[d - 1]),
                    tooltip: _weekdayNames[d - 1],
                    selected: _weekdays.contains(d),
                    onSelected: (v) => setState(
                      () => v ? _weekdays.add(d) : _weekdays.remove(d),
                    ),
                  ),
              ],
            ),
          if (_kind == RepeatKind.everyNDays)
            Row(
              children: [
                const Text('Every'),
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: _interval > 2
                      ? () => setState(() => _interval--)
                      : null,
                ),
                Text('$_interval'),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _interval < 365
                      ? () => setState(() => _interval++)
                      : null,
                ),
                const Text('days'),
              ],
            ),
          if (_kind != RepeatKind.weekdays)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Skip weekends'),
              value: _skipWeekends,
              onChanged: (v) => setState(() => _skipWeekends = v),
            ),
          if (widget.reminders.supported)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Reminder'),
              subtitle: Text(
                _reminder == null ? 'Off' : formatMinutes(_reminder!),
              ),
              trailing: _reminder == null
                  ? null
                  : IconButton(
                      tooltip: 'Remove reminder',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _reminder = null),
                    ),
              onTap: () async {
                final r = _reminder ?? 9 * 60;
                final t = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: r ~/ 60, minute: r % 60),
                );
                if (t != null) {
                  setState(() => _reminder = t.hour * 60 + t.minute);
                }
              },
            ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: const Text('Starts'),
            subtitle: Text(
              '${_months[_start.month - 1]} ${_start.day}, ${_start.year}',
            ),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _start,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (d != null) setState(() => _start = dateOnly(d));
            },
          ),
        ],
      ),
    );
  }
}
