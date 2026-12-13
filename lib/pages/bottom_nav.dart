import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// iOS-style floating bottom menu: a translucent, blurred pill holding the
/// Settings and Tasks buttons with the New task button between them.
class BottomNavPill extends StatelessWidget {
  const BottomNavPill({
    super.key,
    required this.onSettings,
    required this.onTasks,
    required this.onNewTask,
  });

  final VoidCallback onSettings;
  final VoidCallback onTasks;
  final VoidCallback onNewTask;

  @override
  Widget build(BuildContext context) {
    final p = Brutal.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(36),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.surface.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(36),
                border: Border.all(
                  color: p.ink.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _Item(
                        icon: Icons.settings_outlined,
                        label: 'Settings',
                        tooltip: 'Settings',
                        onTap: onSettings,
                      ),
                    ),
                    Tooltip(
                      message: 'New task',
                      child: GestureDetector(
                        onTap: onNewTask,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: p.action,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.add, size: 30, color: p.onAccent),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _Item(
                        icon: Icons.list_alt,
                        label: 'Tasks',
                        tooltip: 'Manage tasks',
                        onTap: onTasks,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 26),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
