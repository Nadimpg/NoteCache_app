import 'package:flutter_test/flutter_test.dart';
import 'package:stash_note/core/utils/calendar_date.dart';
import 'package:stash_note/core/utils/validators.dart';

void main() {
  group('name', () {
    test('requires non-blank text up to 80 characters', () {
      expect(Validators.name(null), isNotNull);
      expect(Validators.name('   '), isNotNull);
      expect(Validators.name('x' * 81), isNotNull);
      expect(Validators.name('x' * 80), isNull);
      expect(Validators.name('  Passport '), isNull);
    });
  });

  group('requiredName / optionalName', () {
    test('required uses the custom message', () {
      expect(Validators.requiredName(' ', 'Enter the room'), 'Enter the room');
      expect(Validators.requiredName('Bedroom', 'x'), isNull);
      expect(Validators.requiredName('x' * 81, 'x'), isNotNull);
    });

    test('optional allows blank but caps length', () {
      expect(Validators.optionalName(null), isNull);
      expect(Validators.optionalName(''), isNull);
      expect(Validators.optionalName('x' * 81), isNotNull);
    });
  });

  group('quantity', () {
    test('text must be a whole number in range', () {
      expect(Validators.quantityText(''), isNotNull);
      expect(Validators.quantityText('abc'), isNotNull);
      expect(Validators.quantityText('-1'), isNotNull);
      expect(Validators.quantityText('100000'), isNotNull);
      expect(Validators.quantityText('0'), isNull);
      expect(Validators.quantityText(' 12 '), isNull);
    });
  });

  group('dates', () {
    final today = DateTime(2026, 12, 14);

    test('purchase date cannot be in the future', () {
      expect(Validators.purchaseDate(null, today), isNull);
      expect(Validators.purchaseDate(today, today), isNull);
      expect(Validators.purchaseDate(DateTime(2026, 12, 15), today), isNotNull);
    });

    test('warranty cannot end before purchase', () {
      final bought = DateTime(2026, 1, 10);
      expect(Validators.warrantyExpiry(null, bought), isNull);
      expect(Validators.warrantyExpiry(DateTime(2026, 1, 9), null), isNull);
      expect(
        Validators.warrantyExpiry(DateTime(2026, 1, 9), bought),
        isNotNull,
      );
      expect(Validators.warrantyExpiry(bought, bought), isNull);
    });
  });

  group('CalendarDate', () {
    test('round-trips through the database format', () {
      final date = DateTime(2026, 3, 7, 18, 45);
      expect(CalendarDate.toDb(date), '2026-03-07');
      expect(CalendarDate.fromDb('2026-03-07'), DateTime(2026, 3, 7));
      expect(CalendarDate.toDb(null), isNull);
      expect(CalendarDate.fromDb(null), isNull);
      expect(CalendarDate.fromDb('garbage'), isNull);
    });
  });
}
