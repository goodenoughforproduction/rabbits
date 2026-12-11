import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rabbits/main.dart';
import 'package:rabbits/models.dart';
import 'package:rabbits/reminders.dart';
import 'package:rabbits/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('recurrence rules', () {
    final start = DateTime(2025, 1, 6); // Monday
    final every3 = Task(
      id: 'a',
      title: 'a',
      kind: RepeatKind.everyNDays,
      startDate: start,
      interval: 3,
    );
    expect(every3.occursOn(DateTime(2025, 1, 9)), isTrue);
    expect(every3.occursOn(DateTime(2025, 1, 10)), isFalse);
    expect(every3.occursOn(DateTime(2025, 1, 5)), isFalse); // before start

    final daily = Task(
      id: 'c',
      title: 'c',
      kind: RepeatKind.daily,
      startDate: start,
      skipWeekends: true,
    );
    expect(daily.occursOn(DateTime(2025, 1, 10)), isTrue); // Friday
    expect(daily.occursOn(DateTime(2025, 1, 11)), isFalse); // Saturday
    expect(daily.occursOn(DateTime(2025, 1, 12)), isFalse); // Sunday
    expect(decodeTasks(encodeTasks([daily])).single.skipWeekends, isTrue);

    final r = Task(
      id: 'r',
      title: 'r',
      kind: RepeatKind.daily,
      startDate: start,
      reminderMinutes: 485,
    );
    expect(decodeTasks(encodeTasks([r])).single.reminderMinutes, 485);
    expect(r.repeatLabel, 'Every day · 08:05');

    final mw = Task(
      id: 'b',
      title: 'b',
      kind: RepeatKind.weekdays,
      startDate: start,
      weekdays: {1, 3},
    );
    expect(mw.occursOn(DateTime(2025, 1, 8)), isTrue);
    expect(mw.occursOn(DateTime(2025, 1, 9)), isFalse);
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
}
