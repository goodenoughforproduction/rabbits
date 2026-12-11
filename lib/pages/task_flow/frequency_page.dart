import 'package:material_ui/material_ui.dart';

import '../../models.dart';
import 'annual_page.dart';
import 'daily_page.dart';
import 'hourly_page.dart';
import 'monthly_page.dart';
import 'once_page.dart';
import 'task_flow.dart';
import 'weekly_pages.dart';

/// Lists the kinds of schedule, each with a short description.
class FrequencyPage extends StatelessWidget {
  const FrequencyPage({super.key, required this.flow});
  final TaskFlow flow;

  @override
  Widget build(BuildContext context) {
    final options = <(RepeatKind, String, String, WidgetBuilder)>[
      (
        RepeatKind.once,
        'Once',
        'Done one time on a chosen day, optionally at a set hour.',
        (_) => OncePage(flow: flow),
      ),
      (
        RepeatKind.hourly,
        'Hourly',
        'Every day, every N hours within a time window.',
        (_) => HourlyPage(flow: flow),
      ),
      (
        RepeatKind.daily,
        'Daily',
        'Every single day.',
        (_) => DailyPage(flow: flow),
      ),
      (
        RepeatKind.weekly,
        'Weekly',
        'On week days, on weekends, or on days you pick.',
        (_) => WeeklyChoicePage(flow: flow),
      ),
      (
        RepeatKind.monthly,
        'Monthly',
        'Once a month, on a chosen day.',
        (_) => MonthlyPage(flow: flow, multiple: false),
      ),
      (
        RepeatKind.monthlyDays,
        'Monthly, several days',
        'On several days of every month, such as the 1st and 15th.',
        (_) => MonthlyPage(flow: flow, multiple: true),
      ),
      (
        RepeatKind.annually,
        'Annually',
        'Once a year, on a chosen date.',
        (_) => AnnualPage(flow: flow),
      ),
    ];

    final current = flow.existing?.kind;
    return Scaffold(
      appBar: AppBar(title: const Text('Select frequency')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (kind, title, subtitle, builder) in options)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                margin: EdgeInsets.zero,
                shape: current == kind
                    ? RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2,
                        ),
                      )
                    : null,
                child: ListTile(
                  title: Text(title),
                  subtitle: Text(subtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: builder)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
