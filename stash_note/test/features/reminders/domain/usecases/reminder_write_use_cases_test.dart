import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/items/domain/entities/item.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder_input.dart';
import 'package:stash_note/features/reminders/domain/entities/scheduled_notification.dart';
import 'package:stash_note/features/reminders/domain/usecases/create_reminder.dart';
import 'package:stash_note/features/reminders/domain/usecases/reminder_rules.dart';
import 'package:stash_note/features/reminders/domain/usecases/set_reminder_enabled.dart';
import 'package:stash_note/features/reminders/domain/usecases/simple_reminder_use_cases.dart';
import 'package:stash_note/features/reminders/domain/usecases/update_reminder.dart';

import '../../../../helpers/mocks.dart';
import '../../../../helpers/reminder_fakes.dart';
import '../../../../helpers/test_database.dart';

void main() {
  late MockReminderRepository reminders;
  late MockItemRepository items;
  late FakeClock clock;

  setUpAll(registerReminderFallbacks);

  setUp(() {
    reminders = MockReminderRepository();
    items = MockItemRepository();
    clock = FakeClock(DateTime(2026, 3, 1, 12));
  });

  Item item({DateTime? warranty, DateTime? expires}) => Item(
    id: 'i1',
    name: 'Drill',
    quantity: 1,
    isFavorite: false,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    warrantyExpiresOn: warranty,
    expiresOn: expires,
  );

  Matcher validationOn(String field) => isA<Err<Object?>>().having(
    (e) => e.failure,
    'failure',
    isA<ValidationFailure>().having((f) => f.field, 'field', field),
  );

  group('CreateReminder', () {
    late CreateReminder create;
    setUp(() => create = CreateReminder(reminders, items, clock));

    test('saves a valid, normalized custom reminder', () async {
      when(() => reminders.createReminder(any()))
          .thenAnswer((_) async => Success(testReminder()));

      final result = await create(
        ReminderInput(
          kind: ReminderKind.custom,
          title: '  Renew passport ',
          customDate: DateTime(2026, 3, 10),
        ),
      );

      expect(result, isA<Success<Reminder>>());
      final saved =
          verify(() => reminders.createReminder(captureAny())).captured.single
              as ReminderInput;
      expect(saved.title, 'Renew passport');
      verifyNever(() => items.getItem(any()));
    });

    test('invalid input never reaches the repository', () async {
      final result = await create(
        const ReminderInput(kind: ReminderKind.custom, title: 'x'),
      );
      expect(result, validationOn(ReminderFields.date));
      verifyNever(() => reminders.createReminder(any()));
    });

    test('warranty reminder uses the item date from the repository', () async {
      when(
        () => items.getItem('i1'),
      ).thenAnswer((_) async => Success(item(warranty: DateTime(2026, 6, 1))));
      when(() => reminders.createReminder(any()))
          .thenAnswer((_) async => Success(testReminder()));

      final result = await create(
        const ReminderInput(
          kind: ReminderKind.warranty,
          itemId: 'i1',
          leadDays: 30,
        ),
      );
      expect(result, isA<Success<Reminder>>());
    });

    test('warranty reminder for an item without warranty date', () async {
      when(() => items.getItem('i1'))
          .thenAnswer((_) async => Success(item(expires: DateTime(2026, 6))));
      final result = await create(
        const ReminderInput(kind: ReminderKind.warranty, itemId: 'i1'),
      );
      expect(result, validationOn(ReminderFields.date));
    });

    test('lead time before today is rejected', () async {
      when(
        () => items.getItem('i1'),
      ).thenAnswer((_) async => Success(item(expires: DateTime(2026, 3, 5))));
      final result = await create(
        const ReminderInput(
          kind: ReminderKind.expiry,
          itemId: 'i1',
          leadDays: 7,
        ),
      );
      expect(result, validationOn(ReminderFields.date));
    });

    test('missing item is reported', () async {
      when(() => items.getItem('i1'))
          .thenAnswer((_) async => const Err(NotFoundFailure()));
      final result = await create(
        const ReminderInput(kind: ReminderKind.expiry, itemId: 'i1'),
      );
      expect(
        result,
        isA<Err<Reminder>>().having(
          (e) => e.failure,
          'f',
          isA<NotFoundFailure>(),
        ),
      );
    });
  });

  group('UpdateReminder', () {
    late UpdateReminder update;
    setUp(() => update = UpdateReminder(reminders, items, clock));

    test('keeps the saved kind and item', () async {
      when(() => reminders.getReminder('r1')).thenAnswer(
        (_) async => Success(
          testReminder(
            kind: ReminderKind.expiry,
            itemId: 'i1',
            itemDate: DateTime(2026, 6),
          ),
        ),
      );
      when(() => items.getItem('i1'))
          .thenAnswer((_) async => Success(item(expires: DateTime(2026, 6))));
      when(() => reminders.updateReminder(any(), any()))
          .thenAnswer((_) async => Success(testReminder()));

      await update(
        const UpdateReminderParams(
          'r1',
          ReminderInput(
            kind: ReminderKind.custom,
            itemId: 'other',
            leadDays: 7,
          ),
        ),
      );

      final saved =
          verify(() => reminders.updateReminder('r1', captureAny()))
                  .captured
                  .single
              as ReminderInput;
      expect(saved.kind, ReminderKind.expiry);
      expect(saved.itemId, 'i1');
      expect(saved.leadDays, 7);
    });

    test('validates the new values', () async {
      when(() => reminders.getReminder('r1'))
          .thenAnswer((_) async => Success(testReminder()));
      final result = await update(
        UpdateReminderParams(
          'r1',
          ReminderInput(
            kind: ReminderKind.custom,
            title: 'x',
            customDate: DateTime(2026, 2, 1),
          ),
        ),
      );
      expect(result, validationOn(ReminderFields.date));
      verifyNever(() => reminders.updateReminder(any(), any()));
    });
  });

  group('SetReminderEnabled', () {
    late SetReminderEnabled setEnabled;
    setUp(() {
      setEnabled = SetReminderEnabled(reminders, clock);
      when(
        () => reminders.setEnabled(any(), isEnabled: any(named: 'isEnabled')),
      ).thenAnswer((_) async => const Success(null));
    });

    test('turning off never needs a check', () async {
      final result = await setEnabled(
        const SetReminderEnabledParams('r1', isEnabled: false),
      );
      expect(result, isA<Success<void>>());
      verifyNever(() => reminders.getReminder(any()));
    });

    test('turning on an upcoming reminder', () async {
      when(() => reminders.getReminder('r1')).thenAnswer(
        (_) async => Success(
          testReminder(customDate: DateTime(2026, 3, 10), isEnabled: false),
        ),
      );
      final result = await setEnabled(
        const SetReminderEnabledParams('r1', isEnabled: true),
      );
      expect(result, isA<Success<void>>());
      verify(() => reminders.setEnabled('r1', isEnabled: true)).called(1);
    });

    test('refuses to turn on a reminder whose time passed', () async {
      when(() => reminders.getReminder('r1')).thenAnswer(
        (_) async => Success(
          testReminder(customDate: DateTime(2026, 2, 1), isEnabled: false),
        ),
      );
      final result = await setEnabled(
        const SetReminderEnabledParams('r1', isEnabled: true),
      );
      expect(result, validationOn(ReminderFields.date));
      verifyNever(
        () => reminders.setEnabled(any(), isEnabled: any(named: 'isEnabled')),
      );
    });

    test('refuses when the item lost its date', () async {
      when(() => reminders.getReminder('r1')).thenAnswer(
        (_) async => Success(
          testReminder(
            kind: ReminderKind.warranty,
            itemId: 'i1',
            isEnabled: false,
          ),
        ),
      );
      final result = await setEnabled(
        const SetReminderEnabledParams('r1', isEnabled: true),
      );
      expect(
        result,
        isA<Err<void>>().having(
          (e) => e.failure.message,
          'message',
          'Add a warranty date to the item first.',
        ),
      );
    });
  });

  group('RequestNotificationPermission', () {
    test('asks only when not granted', () async {
      final scheduler = FakeNotificationScheduler();
      final request = RequestNotificationPermission(scheduler);

      await request();
      expect(scheduler.requestCount, 0);

      scheduler
        ..currentPermission = NotificationPermission.denied
        ..permissionAfterRequest = NotificationPermission.granted;
      expect(await request(), NotificationPermission.granted);
      expect(scheduler.requestCount, 1);
    });
  });
}
