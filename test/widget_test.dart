import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rabbits/main.dart';
import 'package:rabbits/models.dart';
import 'package:rabbits/reminders.dart';
import 'package:rabbits/store.dart';
import 'package:rabbits/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Task task(
    RepeatKind kind, {
    DateTime? start,
    Set<int> weekdays = const {},
    Set<int> monthDays = const {},
    int? month,
    DateShift shift = DateShift.none,
    int? time,
    bool reminder = false,
    int every = 1,
    bool taskable = false,
    int? hStart,
    int? hEnd,
  }) => Task(
    id: 't',
    title: 't',
    kind: kind,
    startDate: start ?? DateTime(2025, 1, 1),
    weekdays: weekdays,
    monthDays: monthDays,
    month: month,
    shift: shift,
    timeMinutes: time,
    reminder: reminder,
    hourlyEvery: every,
    useTaskableHours: taskable,
    hourlyStart: hStart,
    hourlyEnd: hEnd,
  );

  group('recurrence', () {
    test('once happens only on its day', () {
      final t = task(RepeatKind.once, start: DateTime(2025, 3, 10));
      expect(t.occursOn(DateTime(2025, 3, 10)), isTrue);
      expect(t.occursOn(DateTime(2025, 3, 11)), isFalse);
      expect(t.occursOn(DateTime(2025, 3, 9)), isFalse);
    });

    test('daily and hourly happen every day from the start', () {
      for (final k in [RepeatKind.daily, RepeatKind.hourly]) {
        final t = task(k, start: DateTime(2025, 1, 6));
        expect(t.occursOn(DateTime(2025, 1, 5)), isFalse);
        expect(t.occursOn(DateTime(2025, 1, 6)), isTrue);
        expect(t.occursOn(DateTime(2026, 7, 1)), isTrue);
      }
    });

    test('weekly week days, weekends and custom', () {
      final wd = task(RepeatKind.weekly, weekdays: weekDaysSet);
      expect(wd.occursOn(DateTime(2025, 1, 10)), isTrue); // Fri
      expect(wd.occursOn(DateTime(2025, 1, 11)), isFalse); // Sat
      final we = task(RepeatKind.weekly, weekdays: weekendSet);
      expect(we.occursOn(DateTime(2025, 1, 11)), isTrue);
      expect(we.occursOn(DateTime(2025, 1, 13)), isFalse); // Mon
      final c = task(RepeatKind.weekly, weekdays: {1, 3});
      expect(c.occursOn(DateTime(2025, 1, 8)), isTrue); // Wed
      expect(c.occursOn(DateTime(2025, 1, 9)), isFalse);
    });

    test('monthly clamps to the last day of short months', () {
      final t = task(RepeatKind.monthly, monthDays: {31});
      expect(t.occursOn(DateTime(2025, 1, 31)), isTrue);
      expect(t.occursOn(DateTime(2025, 2, 28)), isTrue);
      expect(t.occursOn(DateTime(2025, 2, 27)), isFalse);
      expect(t.occursOn(DateTime(2025, 4, 30)), isTrue);
    });

    test('monthly Nth days', () {
      final t = task(RepeatKind.monthlyDays, monthDays: {1, 15});
      expect(t.occursOn(DateTime(2025, 5, 1)), isTrue);
      expect(t.occursOn(DateTime(2025, 5, 15)), isTrue);
      expect(t.occursOn(DateTime(2025, 5, 14)), isFalse);
    });

    test('monthly shift moves off weekends, before or after', () {
      // 15 Feb 2025 is a Saturday.
      final before = task(
        RepeatKind.monthly,
        monthDays: {15},
        shift: DateShift.before,
      );
      expect(before.occursOn(DateTime(2025, 2, 14)), isTrue);
      expect(before.occursOn(DateTime(2025, 2, 15)), isFalse);
      final after = task(
        RepeatKind.monthly,
        monthDays: {15},
        shift: DateShift.after,
      );
      expect(after.occursOn(DateTime(2025, 2, 17)), isTrue);
      expect(after.occursOn(DateTime(2025, 2, 15)), isFalse);
      // A weekday date does not move.
      expect(after.occursOn(DateTime(2025, 1, 15)), isTrue);
    });

    test('shift can cross into the next or previous month', () {
      // 1 Feb 2025 is a Saturday: moving before lands on Fri 31 Jan.
      final before = task(
        RepeatKind.monthly,
        monthDays: {1},
        shift: DateShift.before,
      );
      expect(before.occursOn(DateTime(2025, 1, 31)), isTrue);
      expect(before.occursOn(DateTime(2025, 2, 1)), isFalse);
      // 31 May 2025 is a Saturday: moving after lands on Mon 2 Jun.
      final after = task(
        RepeatKind.monthly,
        monthDays: {31},
        shift: DateShift.after,
      );
      expect(after.occursOn(DateTime(2025, 6, 2)), isTrue);
    });

    test('annually, including Feb 29 in non-leap years', () {
      final t = task(RepeatKind.annually, month: 6, monthDays: {5});
      expect(t.occursOn(DateTime(2025, 6, 5)), isTrue);
      expect(t.occursOn(DateTime(2026, 6, 5)), isTrue);
      expect(t.occursOn(DateTime(2026, 6, 6)), isFalse);
      final leap = task(RepeatKind.annually, month: 2, monthDays: {29});
      expect(leap.occursOn(DateTime(2028, 2, 29)), isTrue);
      expect(leap.occursOn(DateTime(2027, 2, 28)), isTrue);
    });

    test('legacy every N days still works', () {
      final t = Task(
        id: 'a',
        title: 'a',
        kind: RepeatKind.everyNDays,
        startDate: DateTime(2025, 1, 6),
        interval: 3,
      );
      expect(t.occursOn(DateTime(2025, 1, 9)), isTrue);
      expect(t.occursOn(DateTime(2025, 1, 10)), isFalse);
    });
  });

  group('reminder times', () {
    test('no reminder, no times', () {
      expect(
        task(
          RepeatKind.daily,
          time: 480,
        ).reminderTimes(DateTime(2025, 1, 1), 540, 1020),
        isEmpty,
      );
    });

    test('single time', () {
      final t = task(RepeatKind.daily, time: 485, reminder: true);
      expect(t.reminderTimes(DateTime(2025, 1, 1), 540, 1020), [485]);
    });

    test('hourly uses taskable hours or its own window', () {
      final own = task(
        RepeatKind.hourly,
        reminder: true,
        every: 2,
        hStart: 600,
        hEnd: 840,
      );
      expect(own.reminderTimes(DateTime(2025, 1, 1), 0, 0), [600, 720, 840]);
      final shared = task(
        RepeatKind.hourly,
        reminder: true,
        taskable: true,
        hStart: 600,
        hEnd: 840,
      );
      expect(shared.reminderTimes(DateTime(2025, 1, 1), 540, 660), [
        540,
        600,
        660,
      ]);
    });

    test('weekly per-day time overrides the shared one', () {
      final t = Task(
        id: 'w',
        title: 'w',
        kind: RepeatKind.weekly,
        startDate: DateTime(2025, 1, 1),
        weekdays: {1, 3},
        timeMinutes: 480,
        dayTimes: {3: 600},
        reminder: true,
      );
      expect(t.reminderTimes(DateTime(2025, 1, 6), 0, 0), [480]); // Mon
      expect(t.reminderTimes(DateTime(2025, 1, 8), 0, 0), [600]); // Wed
    });
  });

  group('storage', () {
    test('round trip keeps every field', () {
      final t = Task(
        id: 'x',
        title: 'Pay rent',
        description: 'Landlord',
        kind: RepeatKind.monthlyDays,
        startDate: DateTime(2025, 1, 6),
        monthDays: {1, 15},
        timeMinutes: 485,
        reminder: true,
        shift: DateShift.before,
        dayTimes: {2: 60},
        hourlyEvery: 3,
        useTaskableHours: true,
      );
      final back = decodeTasks(encodeTasks([t])).single;
      expect(back.description, 'Landlord');
      expect(back.kind, RepeatKind.monthlyDays);
      expect(back.monthDays, {1, 15});
      expect(back.timeMinutes, 485);
      expect(back.reminder, isTrue);
      expect(back.shift, DateShift.before);
      expect(back.dayTimes, {2: 60});
      expect(back.hourlyEvery, 3);
      expect(back.useTaskableHours, isTrue);
    });

    test('reads the first storage format', () {
      final old =
          '['
          '{"id":"1","title":"a","kind":"weekdays","start":"2025-01-06","weekdays":[1,3],"interval":1},'
          '{"id":"2","title":"b","kind":"daily","start":"2025-01-06","skipWeekends":true,"reminder":485},'
          '{"id":"3","title":"c","kind":"everyNDays","start":"2025-01-06","interval":3}'
          ']';
      final tasks = decodeTasks(old);
      expect(tasks[0].kind, RepeatKind.weekly);
      expect(tasks[0].weekdays, {1, 3});
      expect(tasks[1].kind, RepeatKind.weekly);
      expect(tasks[1].weekdays, weekDaysSet);
      expect(tasks[1].timeMinutes, 485);
      expect(tasks[1].reminder, isTrue);
      expect(tasks[2].kind, RepeatKind.everyNDays);
      expect(tasks[2].interval, 3);
    });
  });

  testWidgets('new task flow: title gates frequency, then saves', (
    tester,
  ) async {
    // Tall screen so the lazy list builds every frequency card.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      RabbitsApp(store: store, reminders: Reminders.disabled()),
    );

    await tester.tap(find.byTooltip('New task'));
    await tester.pumpAndSettle();
    FilledButton button() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Select frequency'),
    );
    expect(button().onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Stretch');
    await tester.enterText(
      find.widgetWithText(TextField, 'Description (optional)'),
      'Back and legs',
    );
    await tester.pump();
    expect(button().onPressed, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Select frequency'));
    await tester.pumpAndSettle();
    for (final name in [
      'Once',
      'Hourly',
      'Daily',
      'Weekly',
      'Monthly',
      'Monthly, several days',
      'Annually',
    ]) {
      expect(find.text(name), findsOneWidget);
    }

    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(store.tasks.single.title, 'Stretch');
    expect(store.tasks.single.description, 'Back and legs');
    expect(store.tasks.single.kind, RepeatKind.daily);
    expect(find.text('Stretch'), findsOneWidget); // back on the day list
    expect(find.byTooltip('New task'), findsOneWidget);
  });

  testWidgets('swipe right shows yesterday, swipe left shows tomorrow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = TaskStore(await SharedPreferences.getInstance());
    await store.save(
      Task(
        id: '1',
        title: 'Water plants',
        kind: RepeatKind.daily,
        startDate: dateOnly(DateTime.now()).subtract(const Duration(days: 5)),
      ),
    );
    await tester.pumpWidget(
      RabbitsApp(store: store, reminders: Reminders.disabled()),
    );
    expect(find.textContaining('Today'), findsOneWidget);
    expect(find.text('Water plants'), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isTrue,
    );
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );

    await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.textContaining('Yesterday'), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.textContaining('Tomorrow'), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );
  });

  group('dark mode', () {
    double luminance(Color c) => c.computeLuminance();
    double contrast(Color a, Color b) {
      final hi = luminance(a) > luminance(b) ? a : b;
      final lo = hi == a ? b : a;
      return (luminance(hi) + 0.05) / (luminance(lo) + 0.05);
    }

    test('both palettes keep text readable (WCAG AA, 4.5:1)', () {
      for (final p in [Brutal.light, Brutal.dark]) {
        expect(contrast(p.ink, p.paper), greaterThanOrEqualTo(4.5));
        expect(contrast(p.ink, p.surface), greaterThanOrEqualTo(4.5));
        for (final fill in [p.appBar, p.action, p.select, p.done]) {
          expect(contrast(p.onAccent, fill), greaterThanOrEqualTo(4.5));
        }
        expect(contrast(p.error, p.paper), greaterThanOrEqualTo(4.5));
      }
    });

    testWidgets('follows the system brightness', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = TaskStore(await SharedPreferences.getInstance());
      await store.save(
        Task(
          id: '1',
          title: 'Water plants',
          kind: RepeatKind.daily,
          startDate: dateOnly(DateTime.now()),
        ),
      );
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      Future<Brutal> pumpWith(Brightness b) async {
        tester.platformDispatcher.platformBrightnessTestValue = b;
        await tester.pumpWidget(
          RabbitsApp(store: store, reminders: Reminders.disabled()),
        );
        await tester.pumpAndSettle();
        return Brutal.of(tester.element(find.byType(Scaffold).first));
      }

      expect((await pumpWith(Brightness.dark)).paper, Brutal.dark.paper);
      expect((await pumpWith(Brightness.light)).paper, Brutal.light.paper);
    });

    testWidgets('the setting overrides the system and is remembered', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = TaskStore(prefs);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      // The phone is in light mode.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpWidget(
        RabbitsApp(store: store, reminders: Reminders.disabled()),
      );
      Brutal current() =>
          Brutal.of(tester.element(find.byType(Scaffold).first));
      expect(current().paper, Brutal.light.paper);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(current().paper, Brutal.dark.paper);

      // A new store reads what was saved.
      expect(TaskStore(prefs).themeMode.value, ThemeMode.dark);

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(current().paper, Brutal.light.paper);
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(store.themeMode.value, ThemeMode.system);
      expect(current().paper, Brutal.light.paper);
    });
  });
}
