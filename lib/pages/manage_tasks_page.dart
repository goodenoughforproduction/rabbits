import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';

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
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            children: [
              for (final t in store.tasks)
                BrutalCard(
                  child: ListTile(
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
                ),
            ],
          );
        },
      ),
    );
  }
}
