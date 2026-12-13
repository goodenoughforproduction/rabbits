import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import 'task_flow/task_flow.dart' show pickTime;

/// App settings: the appearance (system, light or dark) and "Taskable hours",
/// the window of the day in which tasks can be done. Hourly tasks can use it
/// as their time window.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.store});
  final TaskStore store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          children: [
            const ListTile(title: Text('Appearance')),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: ValueListenableBuilder<ThemeMode>(
                valueListenable: store.themeMode,
                builder: (context, mode, _) => SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto),
                      label: Text('System'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) => store.setThemeMode(s.first),
                ),
              ),
            ),
            const ListTile(title: Text('Navigation bar')),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: ValueListenableBuilder<bool>(
                valueListenable: store.navAtBottom,
                builder: (context, bottom, _) => SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.vertical_align_top),
                      label: Text('Top'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.vertical_align_bottom),
                      label: Text('Bottom'),
                    ),
                  ],
                  selected: {bottom},
                  onSelectionChanged: (s) => store.setNavAtBottom(s.first),
                ),
              ),
            ),
            const ListTile(
              title: Text('Taskable hours'),
              subtitle: Text(
                'When tasks can be done. Hourly tasks can use it.',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined),
              title: const Text('Starts'),
              subtitle: Text(formatMinutes(store.taskableStart)),
              onTap: () async {
                final t = await pickTime(context, store.taskableStart);
                if (t != null && t < store.taskableEnd) {
                  await store.setTaskableHours(t, store.taskableEnd);
                } else if (t != null && context.mounted) {
                  _warn(context);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.nights_stay_outlined),
              title: const Text('Ends'),
              subtitle: Text(formatMinutes(store.taskableEnd)),
              onTap: () async {
                final t = await pickTime(context, store.taskableEnd);
                if (t != null && t > store.taskableStart) {
                  await store.setTaskableHours(store.taskableStart, t);
                } else if (t != null && context.mounted) {
                  _warn(context);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _warn(BuildContext context) => ScaffoldMessenger.of(context)
      .showSnackBar(
        const SnackBar(content: Text('The end must be after the start.')),
      );
}
