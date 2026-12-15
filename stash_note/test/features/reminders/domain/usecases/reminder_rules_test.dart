import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder.dart';
import 'package:stash_note/features/reminders/domain/entities/reminder_input.dart';
import 'package:stash_note/features/reminders/domain/usecases/reminder_rules.dart';

void main() {
  final now = DateTime(2026, 3, 10, 12);

  Map<String, String> validate(ReminderInput input, {DateTime? itemDate}) =>
      validateReminderInput(input.normalized(), now: now, itemDate: itemDate);

  group('custom', () {
    test('valid future reminder passes', () {
      expect(
        validate(
          ReminderInput(
            kind: ReminderKind.custom,
            title: 'Renew passport',
            customDate: DateTime(2026, 3, 11),
          ),
        ),
        isEmpty,
      );
    });

    test('requires title and date', () {
      expect(validate(const ReminderInput(kind: ReminderKind.custom)), {
        ReminderFields.title: 'Enter a title',
        ReminderFields.date: 'Choose a date',
      });
    });

    test('rejects a time that already passed today', () {
      final errors = validate(
        ReminderInput(
          kind: ReminderKind.custom,
          title: 'x',
          customDate: DateTime(2026, 3, 10),
          minuteOfDay: 11 * 60,
        ),
      );
      expect(errors[ReminderFields.date], 'Choose a time in the future');
    });

    test('later today is fine', () {
      expect(
        validate(
          ReminderInput(
            kind: ReminderKind.custom,
            title: 'x',
            customDate: DateTime(2026, 3, 10),
            minuteOfDay: 12 * 60 + 1,
          ),
        ),
        isEmpty,
      );
    });

    test('a past date is allowed when the reminder is off', () {
      expect(
        validate(
          ReminderInput(
            kind: ReminderKind.custom,
            title: 'x',
            customDate: DateTime(2026, 1, 1),
            isEnabled: false,
          ),
        ),
        isEmpty,
      );
    });

    test('title longer than 80 characters is rejected', () {
      final errors = validate(
        ReminderInput(
          kind: ReminderKind.custom,
          title: 'a' * 81,
          customDate: DateTime(2026, 4),
        ),
      );
      expect(errors, contains(ReminderFields.title));
    });
  });

  group('warranty / expiry', () {
    test('needs an item', () {
      expect(validate(const ReminderInput(kind: ReminderKind.warranty)), {
        ReminderFields.item: 'Choose an item',
      });
    });

    test('needs the item date', () {
      expect(
        validate(const ReminderInput(kind: ReminderKind.expiry, itemId: 'i')),
        {
          ReminderFields.date:
              'This item has no expiry date. Add one to the item first.',
        },
      );
    });

    test('lead time that lands in the past is rejected', () {
      final errors = validate(
        const ReminderInput(
          kind: ReminderKind.warranty,
          itemId: 'i',
          leadDays: 30,
        ),
        itemDate: DateTime(2026, 3, 20),
      );
      expect(
        errors[ReminderFields.date],
        'That day has already passed. Choose a shorter lead time.',
      );
    });

    test('shorter lead time is accepted', () {
      expect(
        validate(
          const ReminderInput(
            kind: ReminderKind.warranty,
            itemId: 'i',
            leadDays: 7,
          ),
          itemDate: DateTime(2026, 3, 20),
        ),
        isEmpty,
      );
    });

    test('lead days out of range', () {
      expect(
        validate(
          const ReminderInput(
            kind: ReminderKind.warranty,
            itemId: 'i',
            leadDays: 400,
          ),
          itemDate: DateTime(2028),
        ),
        contains(ReminderFields.leadDays),
      );
    });
  });

  test('time out of range', () {
    expect(
      validate(
        ReminderInput(
          kind: ReminderKind.custom,
          title: 'x',
          customDate: DateTime(2026, 4),
          minuteOfDay: 1440,
        ),
      ),
      contains(ReminderFields.time),
    );
  });
}
