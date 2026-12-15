import 'package:material_ui/material_ui.dart';

import '../../domain/entities/reminder.dart';
import 'reminder_labels.dart';

/// One reminder row: kind icon, title, when it goes off, on/off switch.
class ReminderTile extends StatelessWidget {
  const ReminderTile({
    super.key,
    required this.reminder,
    required this.now,
    required this.isBusy,
    required this.onTap,
    required this.onToggle,
  });

  final Reminder reminder;

  /// When the list was computed.
  final DateTime now;
  final bool isBusy;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  String _subtitle(BuildContext context) {
    final at = reminder.fireAt;
    if (at == null) {
      return reminder.kind == ReminderKind.warranty
          ? 'The item has no warranty date'
          : 'The item has no expiry date';
    }
    final when = ReminderLabels.when(context, at);
    if (!at.isAfter(now)) return 'Was due $when';
    return reminder.isEnabled ? when : 'Off · $when';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = reminder.statusAt(now) != ReminderStatus.upcoming;
    final title = ReminderLabels.title(reminder);

    return ListTile(
      onTap: onTap,
      leading: Icon(
        ReminderLabels.icon(reminder.kind),
        color: muted ? scheme.onSurfaceVariant : scheme.primary,
      ),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(_subtitle(context)),
      trailing: Switch(
        value: reminder.isEnabled,
        onChanged: isBusy ? null : onToggle,
      ),
    );
  }
}
