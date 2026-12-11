import 'package:material_ui/material_ui.dart';

import 'frequency_page.dart';
import 'task_flow.dart';

/// First page of the flow: title and an optional description.
class TaskDetailsPage extends StatefulWidget {
  const TaskDetailsPage({super.key, required this.flow});
  final TaskFlow flow;

  @override
  State<TaskDetailsPage> createState() => _TaskDetailsPageState();
}

class _TaskDetailsPageState extends State<TaskDetailsPage> {
  late final _title = TextEditingController(text: widget.flow.title);
  late final _description = TextEditingController(
    text: widget.flow.description,
  );

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _hasTitle => _title.text.trim().isNotEmpty;

  void _next() {
    widget.flow.title = _title.text.trim();
    widget.flow.description = _description.text.trim();
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => FrequencyPage(flow: widget.flow)));
  }

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      title: widget.flow.existing == null ? 'New task' : 'Edit task',
      buttonLabel: 'Select frequency',
      onPressed: _hasTitle ? _next : null,
      children: [
        TextField(
          controller: _title,
          autofocus: widget.flow.existing == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Title'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _description,
          textCapitalization: TextCapitalization.sentences,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Description (optional)',
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }
}
