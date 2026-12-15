import 'dart:convert';

import '../../domain/entities/scheduled_notification.dart';

/// Encodes what the system can't tell us back about a pending
/// notification (its reminder and fire instant) into the payload string,
/// so a sync can detect unchanged notifications.
abstract final class NotificationPayload {
  static String encode(ScheduledNotification n) => jsonEncode({
    'r': n.reminderId,
    'i': ?n.itemId,
    't': n.fireAt.millisecondsSinceEpoch,
  });

  /// Rebuilds a pending notification. Unreadable payloads produce a value
  /// that never equals a real one, so it gets replaced or cancelled.
  static ScheduledNotification decode({
    required int id,
    String? title,
    String? body,
    String? payload,
  }) {
    final data = _parse(payload);
    final millis = data?['t'];
    return ScheduledNotification(
      id: id,
      title: title ?? '',
      body: body ?? '',
      fireAt: DateTime.fromMillisecondsSinceEpoch(
        millis is int ? millis : 0,
        isUtc: true,
      ),
      reminderId: data?['r'] is String ? data!['r'] as String : '',
      itemId: data?['i'] is String ? data!['i'] as String : null,
    );
  }

  static NotificationTap? tap(String? payload) {
    final data = _parse(payload);
    final reminderId = data?['r'];
    if (reminderId is! String) return null;
    final itemId = data?['i'];
    return NotificationTap(
      reminderId: reminderId,
      itemId: itemId is String ? itemId : null,
    );
  }

  static Map<String, Object?>? _parse(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final value = jsonDecode(payload);
      return value is Map<String, Object?> ? value : null;
    } on FormatException {
      return null;
    }
  }
}
