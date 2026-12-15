/// A notification that should be (or is) scheduled on the device.
///
/// Value equality: two equal instances mean nothing needs rescheduling.
class ScheduledNotification {
  const ScheduledNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.fireAt,
    required this.reminderId,
    this.itemId,
  });

  /// The reminder's stable notification id.
  final int id;
  final String title;
  final String body;

  /// The exact instant (UTC).
  final DateTime fireAt;
  final String reminderId;
  final String? itemId;

  @override
  bool operator ==(Object other) =>
      other is ScheduledNotification &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.fireAt.isAtSameMomentAs(fireAt) &&
      other.reminderId == reminderId &&
      other.itemId == itemId;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    body,
    fireAt.millisecondsSinceEpoch,
    reminderId,
    itemId,
  );

  @override
  String toString() =>
      'ScheduledNotification($id, "$title", ${fireAt.toIso8601String()})';
}

/// The user tapped a reminder notification.
class NotificationTap {
  const NotificationTap({required this.reminderId, this.itemId});

  final String reminderId;
  final String? itemId;
}

/// Whether the app may show notifications.
enum NotificationPermission { granted, denied }
