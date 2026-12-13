import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../reminders.dart';
import '../store.dart';
import '../theme.dart';
import 'bottom_nav.dart';
import 'manage_tasks_page.dart';
import 'settings_page.dart';
import 'task_flow/details_page.dart';
import 'task_flow/task_flow.dart';

String _title(int offset, DateTime d) {
  final label = switch (offset) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ => weekdayNames[d.weekday - 1],
  };
  return '$label, ${monthNames[d.month - 1]} ${d.day}';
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
  bool _calendarOpen = false;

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

  /// Opens the new/edit task flow. The flow saves the task itself.
  Future<void> _edit([Task? task]) async {
    final flow = TaskFlow(
      store: widget.store,
      reminders: widget.reminders,
      defaultStart: _dayFor(_page),
      existing: task,
    );
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => TaskDetailsPage(flow: flow)),
    );
  }

  /// Jumps to the page showing [day] and closes the calendar.
  void _pickDay(DateTime day) {
    final days = DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(_today.year, _today.month, _today.day)).inDays;
    setState(() => _calendarOpen = false);
    _controller.jumpToPage(_origin + days);
  }

  Widget _buildCalendar(BuildContext context) {
    final p = Brutal.of(context);
    final current = _dayFor(_page);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.6;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(bottom: p.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CalendarDatePicker(
              key: ValueKey(current),
              initialDate: current,
              firstDate: DateTime(_today.year - 10),
              lastDate: DateTime(_today.year + 10, 12, 31),
              onDateChanged: _pickDay,
            ),
            TextButton.icon(
              onPressed: () => setState(() => _calendarOpen = false),
              icon: const Icon(Icons.keyboard_arrow_up),
              label: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  void _openSettings() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => SettingsPage(store: widget.store)));

  void _openTasks() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ManageTasks(store: widget.store, onEdit: _edit),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final offset = _page - _origin;
    return ValueListenableBuilder<bool>(
      valueListenable: widget.store.navAtBottom,
      builder: (context, bottom, _) => Scaffold(
        extendBody: bottom,
        appBar: AppBar(
          title: Text(_title(offset, _dayFor(_page))),
          actions: [
            IconButton(
              tooltip: _calendarOpen ? 'Hide calendar' : 'Show calendar',
              icon: const Icon(Icons.calendar_month),
              onPressed: () => setState(() => _calendarOpen = !_calendarOpen),
            ),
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
            if (!bottom) ...[
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: _openSettings,
              ),
              IconButton(
                tooltip: 'Manage tasks',
                icon: const Icon(Icons.list_alt),
                onPressed: _openTasks,
              ),
            ],
          ],
        ),
        body: Column(
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: _calendarOpen
                  ? _buildCalendar(context)
                  : const SizedBox(width: double.infinity),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (p) => setState(() => _page = p),
                itemBuilder: (context, page) =>
                    DayList(store: widget.store, day: _dayFor(page)),
              ),
            ),
          ],
        ),
        bottomNavigationBar: bottom
            ? BottomNavPill(
                onSettings: _openSettings,
                onTasks: _openTasks,
                onNewTask: _edit,
              )
            : null,
        floatingActionButton: bottom
            ? null
            : BrutalShadow(
                child: FloatingActionButton(
                  tooltip: 'New task',
                  onPressed: _edit,
                  child: const Icon(Icons.add, size: 30),
                ),
              ),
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
        final tasks = store.occurrencesOn(day);
        // Only today's tasks can be checked or unchecked.
        final editable = day == dateOnly(DateTime.now());
        if (tasks.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BrutalCard(
                    margin: const EdgeInsets.fromLTRB(0, 0, 4, 20),
                    child: Image.asset(
                      'assets/branding/rabbits_logo.jpeg',
                      width: 160,
                      height: 160,
                      semanticLabel: 'Rabbits logo',
                    ),
                  ),
                  Text(
                    'Nothing scheduled',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 96),
          children: [
            for (final o in tasks)
              BrutalCard(
                color: store.isDone(o.task, day, o.minutes)
                    ? Brutal.of(context).done
                    : null,
                child: CheckboxListTile(
                  key: ValueKey('${o.task.id}|${dayKey(day)}|${o.minutes}'),
                  value: store.isDone(o.task, day, o.minutes),
                  onChanged: editable
                      ? (v) => store.setDone(o.task, day, v ?? false, o.minutes)
                      : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    o.minutes == null
                        ? o.task.title
                        : '${formatMinutes(o.minutes!)}  ${o.task.title}',
                    style: Brutal.cardTitle.copyWith(
                      decoration: store.isDone(o.task, day, o.minutes)
                          ? TextDecoration.lineThrough
                          : null,
                      decorationThickness: 3,
                    ),
                  ),
                  subtitle: Text(
                    o.task.description.isEmpty
                        ? o.task.repeatLabel
                        : '${o.task.description}\n${o.task.repeatLabel}',
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
