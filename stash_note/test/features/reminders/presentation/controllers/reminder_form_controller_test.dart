import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/state/view_state.dart';
import 'package:stash_note/features/items/domain/entities/item.dart';
import 'package:stash_note/features/items/domain/usecases/get_item.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder_input.dart';
import 'package:stash_note/features/reminders/domain/entities/scheduled_notification.dart';
import 'package:stash_note/features/reminders/domain/usecases/create_reminder.dart';
import 'package:stash_note/features/reminders/domain/usecases/reminder_rules.dart';
import 'package:stash_note/features/reminders/domain/usecases/simple_reminder_use_cases.dart';
import 'package:stash_note/features/reminders/domain/usecases/update_reminder.dart';
import 'package:stash_note/features/reminders/presentation/controllers/reminder_form_controller.dart';

import '../../../../helpers/mocks.dart';
import '../../../../helpers/reminder_fakes.dart';
import '../../../../helpers/test_database.dart';

void main() {
  late MockReminderRepository reminders;
  late MockItemRepository items;
  late FakeNotificationScheduler scheduler;
  late List<String> messages;

  final drill = Item(
    id: 'i1',
    name: 'Drill',
    quantity: 1,
    isFavorite: false,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    warrantyExpiresOn: DateTime(2027, 1, 31),
  );

  setUpAll(() {
    registerMockFallbacks();
    registerReminderFallbacks();
  });

  setUp(() {
    Get.testMode = true;
    reminders = MockReminderRepository();
    items = MockItemRepository();
    scheduler = FakeNotificationScheduler();
    messages = [];
    when(() => items.getItem('i1')).thenAnswer((_) async => Success(drill));
    when(() => reminders.getReminders(itemId: any(named: 'itemId')))
        .thenAnswer((_) async => const Success([]));
    when(() => reminders.createReminder(any()))
        .thenAnswer((_) async => Success(testReminder()));
    when(() => reminders.updateReminder(any(), any()))
        .thenAnswer((_) async => Success(testReminder()));
    when(() => reminders.deleteReminder(any()))
        .thenAnswer((_) async => const Success(null));
  });
  tearDown(Get.reset);

  Future<ReminderFormController> build({
    String? reminderId,
    String? itemId,
  }) async {
    final clock = FakeClock(DateTime(2026, 12, 14, 10));
    final controller = Get.put(
      ReminderFormController(
        getReminder: GetReminder(reminders),
        getReminders: GetReminders(reminders),
        getItem: GetItem(items),
        createReminder: CreateReminder(reminders, items, clock),
        updateReminder: UpdateReminder(reminders, items, clock),
        deleteReminder: DeleteReminder(reminders),
        requestPermission: RequestNotificationPermission(scheduler),
        clock: clock,
        reminderId: reminderId,
        itemId: itemId,
      ),
    );
    controller.messages.listen(messages.add);
    while (controller.loadState.value is ViewLoading) {
      await Future<void>.delayed(Duration.zero);
    }
    return controller;
  }

  Future<String?> lastMessage() async {
    await Future<void>.delayed(Duration.zero);
    return messages.isEmpty ? null : messages.last;
  }

  ReminderInput capturedCreate() =>
      verify(() => reminders.createReminder(captureAny())).captured.single
          as ReminderInput;

  group('new custom reminder', () {
    test('only custom kind, defaults to 09:00 and on', () async {
      final c = await build();
      final data = (c.loadState.value as ViewSuccess<ReminderFormData>).data;
      expect(data.canChooseKind, isFalse);
      expect(c.kind.value, ReminderKind.custom);
      expect(c.minuteOfDay.value, 540);
      expect(c.isEnabled.value, isTrue);
      expect(c.hasUnsavedChanges, isFalse);
    });

    test('shows every field error on save, then live', () async {
      final c = await build();
      await c.save();
      expect(c.errorFor(ReminderFields.title), 'Enter a title');
      expect(c.errorFor(ReminderFields.date), 'Choose a date');
      expect(await lastMessage(), 'Please check the highlighted fields.');
      verifyNever(() => reminders.createReminder(any()));

      c.titleController.text = 'Renew passport';
      c.onFieldChanged();
      expect(c.errorFor(ReminderFields.title), isNull);
    });

    test('saves with date, time and asks for permission', () async {
      final c = await build();
      c.titleController.text = 'Renew passport';
      c.setCustomDate(DateTime(2026, 12, 20));
      c.setTime(hour: 18, minute: 5);
      expect(c.previewFireAt, DateTime(2026, 12, 20, 18, 5));
      expect(c.isPreviewPast, isFalse);
      expect(c.hasUnsavedChanges, isTrue);

      scheduler.currentPermission = NotificationPermission.denied;
      scheduler.permissionAfterRequest = NotificationPermission.granted;
      await c.save();

      final input = capturedCreate();
      expect(input.title, 'Renew passport');
      expect(input.customDate, DateTime(2026, 12, 20));
      expect(input.minuteOfDay, 18 * 60 + 5);
      expect(scheduler.requestCount, 1);
      expect(await lastMessage(), 'Reminder saved');
    });

    test('permission denied: still saves and explains', () async {
      final c = await build();
      c.titleController.text = 'Renew passport';
      c.setCustomDate(DateTime(2026, 12, 20));
      scheduler
        ..currentPermission = NotificationPermission.denied
        ..permissionAfterRequest = NotificationPermission.denied;

      await c.save();

      verify(() => reminders.createReminder(any())).called(1);
      expect(await lastMessage(), contains('notifications are off'));
    });

    test('saving a reminder that is off does not ask for permission', () async {
      final c = await build();
      c.titleController.text = 'Someday';
      c.setCustomDate(DateTime(2026, 12, 20));
      c.setEnabled(false);
      scheduler.currentPermission = NotificationPermission.denied;

      await c.save();

      expect(scheduler.requestCount, 0);
      expect(capturedCreate().isEnabled, isFalse);
      expect(await lastMessage(), 'Reminder saved');
    });

    test('earlier today is rejected', () async {
      final c = await build();
      c.titleController.text = 'x';
      c.setCustomDate(DateTime(2026, 12, 14));
      c.setTime(hour: 9, minute: 0);
      expect(c.isPreviewPast, isTrue);
      await c.save();
      expect(c.errorFor(ReminderFields.date), 'Choose a time in the future');
    });
  });

  group('new reminder for an item', () {
    test('offers kinds with dates, picks the first available', () async {
      final c = await build(itemId: 'i1');
      final data = (c.loadState.value as ViewSuccess<ReminderFormData>).data;
      expect(data.canChooseKind, isTrue);
      expect(data.kinds, {
        ReminderKind.warranty: null,
        ReminderKind.expiry: 'No date',
        ReminderKind.custom: null,
      });
      expect(c.kind.value, ReminderKind.warranty);
      expect(c.itemName, 'Drill');
      expect(c.itemDate, DateTime(2027, 1, 31));

      c.selectKind(ReminderKind.expiry);
      expect(c.kind.value, ReminderKind.warranty, reason: 'unavailable');
    });

    test('kinds that already have a reminder are not offered', () async {
      when(() => reminders.getReminders(itemId: 'i1')).thenAnswer(
        (_) async =>
            Success([testReminder(kind: ReminderKind.warranty, itemId: 'i1')]),
      );
      final c = await build(itemId: 'i1');
      final data = (c.loadState.value as ViewSuccess<ReminderFormData>).data;
      expect(data.kinds[ReminderKind.warranty], 'Already set');
      expect(c.kind.value, ReminderKind.custom);
    });

    test('saves a warranty reminder with lead time', () async {
      final c = await build(itemId: 'i1');
      c.setLeadDays(30);
      expect(c.previewFireAt, DateTime(2027, 1, 1, 9));

      await c.save();

      final input = capturedCreate();
      expect(input.kind, ReminderKind.warranty);
      expect(input.itemId, 'i1');
      expect(input.leadDays, 30);
    });

    test('conflict from the repository is shown', () async {
      when(() => reminders.createReminder(any())).thenAnswer(
        (_) async => const Err(
          ConflictFailure('This item already has a warranty reminder.'),
        ),
      );
      final c = await build(itemId: 'i1');
      await c.save();
      expect(await lastMessage(), 'This item already has a warranty reminder.');
    });

    test('missing item shows an error state', () async {
      when(() => items.getItem('i1'))
          .thenAnswer((_) async => const Err(NotFoundFailure()));
      final c = await build(itemId: 'i1');
      expect(c.loadState.value, isA<ViewError<ReminderFormData>>());
    });
  });

  group('edit', () {
    final existing = testReminder(
      id: 'r9',
      kind: ReminderKind.expiry,
      itemId: 'i1',
      itemName: 'Milk',
      itemDate: DateTime(2026, 12, 30),
      leadDays: 7,
      minuteOfDay: 600,
    );

    setUp(() {
      when(() => reminders.getReminder('r9'))
          .thenAnswer((_) async => Success(existing));
      when(() => items.getItem('i1')).thenAnswer(
        (_) async => Success(
          Item(
            id: 'i1',
            name: 'Milk',
            quantity: 1,
            isFavorite: false,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
            expiresOn: DateTime(2026, 12, 30),
          ),
        ),
      );
    });

    test('fills the form from the saved reminder', () async {
      final c = await build(reminderId: 'r9');
      expect(c.isEditing, isTrue);
      expect(c.kind.value, ReminderKind.expiry);
      expect(c.leadDays.value, 7);
      expect(c.minuteOfDay.value, 600);
      expect(c.itemName, 'Milk');
      expect(c.itemDate, DateTime(2026, 12, 30));
      expect(c.hasUnsavedChanges, isFalse);
    });

    test('updates the reminder', () async {
      final c = await build(reminderId: 'r9');
      c.setLeadDays(1);
      await c.save();
      final input =
          verify(() => reminders.updateReminder('r9', captureAny()))
                  .captured
                  .single
              as ReminderInput;
      expect(input.leadDays, 1);
      expect(await lastMessage(), 'Reminder saved');
    });

    test('deletes the reminder', () async {
      final c = await build(reminderId: 'r9');
      await c.delete();
      verify(() => reminders.deleteReminder('r9')).called(1);
      expect(await lastMessage(), 'Reminder deleted');
    });
  });
}
