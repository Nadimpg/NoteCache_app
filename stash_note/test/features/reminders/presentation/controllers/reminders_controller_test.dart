import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/state/view_state.dart';
import 'package:stash_note/features/items/domain/usecases/watch_item_changes.dart';
import 'package:stash_note/features/reminders/domain/entities/scheduled_notification.dart';
import 'package:stash_note/features/reminders/domain/usecases/group_reminders.dart';
import 'package:stash_note/features/reminders/domain/usecases/set_reminder_enabled.dart';
import 'package:stash_note/features/reminders/domain/usecases/simple_reminder_use_cases.dart';
import 'package:stash_note/features/reminders/presentation/controllers/reminders_controller.dart';

import '../../../../helpers/mocks.dart';
import '../../../../helpers/reminder_fakes.dart';
import '../../../../helpers/test_database.dart';

void main() {
  late MockReminderRepository reminders;
  late MockItemRepository items;
  late FakeNotificationScheduler scheduler;
  late StreamController<void> reminderChanges;
  late List<String> messages;

  setUp(() {
    Get.testMode = true;
    reminders = MockReminderRepository();
    items = MockItemRepository();
    scheduler = FakeNotificationScheduler();
    reminderChanges = StreamController<void>.broadcast();
    messages = [];
    when(() => reminders.changes).thenAnswer((_) => reminderChanges.stream);
    when(() => items.changes).thenAnswer((_) => const Stream.empty());
    when(() => reminders.setEnabled(any(), isEnabled: any(named: 'isEnabled')))
        .thenAnswer((_) async => const Success(null));
  });
  tearDown(() async {
    Get.reset();
    await reminderChanges.close();
  });

  Future<RemindersController> build() async {
    final clock = FakeClock(DateTime(2026, 3, 1, 12));
    final controller = Get.put(
      RemindersController(
        getReminders: GetReminders(reminders),
        setEnabled: SetReminderEnabled(reminders, clock),
        watchReminderChanges: WatchReminderChanges(reminders),
        watchItemChanges: WatchItemChanges(items),
        getPermission: GetNotificationPermission(scheduler),
        requestPermission: RequestNotificationPermission(scheduler),
        clock: clock,
      ),
    );
    controller.messages.listen(messages.add);
    while (controller.state.value is ViewLoading ||
        controller.permission.value == null) {
      await Future<void>.delayed(Duration.zero);
    }
    return controller;
  }

  Future<String?> lastMessage() async {
    await Future<void>.delayed(Duration.zero);
    return messages.isEmpty ? null : messages.last;
  }

  void stubList(List<Object> list) =>
      when(() => reminders.getReminders(itemId: any(named: 'itemId')))
          .thenAnswer((_) async => Success(list.cast()));

  test('empty, success and error states', () async {
    stubList([]);
    expect((await build()).state.value, isA<ViewEmpty<ReminderGroups>>());
    Get.reset();

    stubList([testReminder(customDate: DateTime(2026, 3, 10))]);
    final c = await build();
    final groups = (c.state.value as ViewSuccess<ReminderGroups>).data;
    expect(groups.upcoming, hasLength(1));
    Get.reset();

    when(() => reminders.getReminders(itemId: any(named: 'itemId')))
        .thenAnswer((_) async => const Err(DatabaseFailure()));
    expect((await build()).state.value, isA<ViewError<ReminderGroups>>());
  });

  test('reloads silently when reminders change', () async {
    stubList([testReminder(customDate: DateTime(2026, 3, 10))]);
    final c = await build();
    stubList([
      testReminder(customDate: DateTime(2026, 3, 10)),
      testReminder(id: 'r2', customDate: DateTime(2026, 3, 11)),
    ]);
    reminderChanges.add(null);
    while ((c.state.value as ViewSuccess<ReminderGroups>)
            .data
            .upcoming
            .length !=
        2) {
      await Future<void>.delayed(Duration.zero);
    }
  });

  test('permission banner and Allow', () async {
    stubList([]);
    scheduler
      ..currentPermission = NotificationPermission.denied
      ..permissionAfterRequest = NotificationPermission.denied;
    final c = await build();
    expect(c.showPermissionBanner, isTrue);

    await c.allowNotifications();
    expect(c.showPermissionBanner, isTrue);
    expect(await lastMessage(), notificationsBlockedMessage);

    scheduler.permissionAfterRequest = NotificationPermission.granted;
    await c.allowNotifications();
    expect(c.showPermissionBanner, isFalse);
  });

  test('turning a reminder on asks for permission', () async {
    final off = testReminder(
      customDate: DateTime(2026, 3, 10),
      isEnabled: false,
    );
    stubList([off]);
    when(() => reminders.getReminder('r1'))
        .thenAnswer((_) async => Success(off));
    scheduler
      ..currentPermission = NotificationPermission.denied
      ..permissionAfterRequest = NotificationPermission.denied;
    final c = await build();

    await c.toggle(off, isEnabled: true);

    verify(() => reminders.setEnabled('r1', isEnabled: true)).called(1);
    expect(scheduler.requestCount, 1);
    expect(await lastMessage(), contains('notifications are off'));
    expect(c.busyIds, isEmpty);
  });

  test('turning on a past reminder shows why it cannot', () async {
    final past = testReminder(
      customDate: DateTime(2026, 2, 1),
      isEnabled: false,
    );
    stubList([past]);
    when(() => reminders.getReminder('r1'))
        .thenAnswer((_) async => Success(past));
    final c = await build();

    await c.toggle(past, isEnabled: true);

    verifyNever(
      () => reminders.setEnabled(any(), isEnabled: any(named: 'isEnabled')),
    );
    expect(await lastMessage(), contains('has passed'));
  });

  test('turning off saves without asking', () async {
    final on = testReminder(customDate: DateTime(2026, 3, 10));
    stubList([on]);
    final c = await build();
    await c.toggle(on, isEnabled: false);
    verify(() => reminders.setEnabled('r1', isEnabled: false)).called(1);
    expect(scheduler.requestCount, 0);
  });
}
