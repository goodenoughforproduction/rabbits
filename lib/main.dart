import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_screen_widget.dart';
import 'pages/day_pager.dart';
import 'reminders.dart';
import 'store.dart';
import 'theme.dart';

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
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: store.themeMode,
      builder: (context, mode, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Rabbits',
        theme: buildBrutalTheme(Brutal.light),
        darkTheme: buildBrutalTheme(Brutal.dark),
        themeMode: mode,
        home: DayPager(store: store, reminders: reminders),
      ),
    );
  }
}
