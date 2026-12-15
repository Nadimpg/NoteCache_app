import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/features/reminders/data/models/notification_payload.dart';
import 'package:stash_note/features/reminders/domain/entities/scheduled_notification.dart';

void main() {
  final notification = ScheduledNotification(
    id: 7,
    title: 'Expiring: Milk',
    body: 'It expires today.',
    fireAt: DateTime.utc(2026, 3, 10, 3),
    reminderId: 'r7',
    itemId: 'milk',
  );

  test('round-trips through the payload', () {
    final decoded = NotificationPayload.decode(
      id: 7,
      title: notification.title,
      body: notification.body,
      payload: NotificationPayload.encode(notification),
    );
    expect(decoded, notification);
  });

  test('round-trips without an item', () {
    final custom = ScheduledNotification(
      id: 1,
      title: 'Call',
      body: 'Your StashNote reminder.',
      fireAt: DateTime.utc(2026, 1, 1),
      reminderId: 'r1',
    );
    final payload = NotificationPayload.encode(custom);
    expect(
      NotificationPayload.decode(
        id: 1,
        title: custom.title,
        body: custom.body,
        payload: payload,
      ),
      custom,
    );
    expect(payload, isNot(contains('"i"')));
  });

  test('tap carries reminder and item ids', () {
    final tap = NotificationPayload.tap(
      NotificationPayload.encode(notification),
    );
    expect(tap?.reminderId, 'r7');
    expect(tap?.itemId, 'milk');
  });

  test('unreadable payloads never equal a real notification', () {
    for (final payload in [null, '', 'not json', '[1,2]', '{"t":"x"}']) {
      final decoded = NotificationPayload.decode(
        id: 7,
        title: notification.title,
        body: notification.body,
        payload: payload,
      );
      expect(decoded, isNot(notification));
      expect(NotificationPayload.tap(payload), isNull);
    }
  });
}
