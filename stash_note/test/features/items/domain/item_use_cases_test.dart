import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/features/items/domain/entities/item.dart';
import 'package:stash_note/features/items/domain/entities/item_input.dart';
import 'package:stash_note/features/items/domain/entities/photo_change.dart';
import 'package:stash_note/features/items/domain/usecases/create_item.dart';
import 'package:stash_note/features/items/domain/usecases/delete_item.dart';
import 'package:stash_note/features/items/domain/usecases/item_input_rules.dart';
import 'package:stash_note/features/items/domain/usecases/update_item.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/test_database.dart';

/// A complete, valid input; tests change one thing at a time.
ItemInput valid({
  String name = 'Passport',
  String? categoryId = 'docs',
  String? roomName = 'Study',
  String? storageName,
  String? description,
  int quantity = 1,
  DateTime? purchaseDate,
  DateTime? warrantyExpiresOn,
  DateTime? expiresOn,
  PhotoChange photo = const KeepPhoto(),
}) => ItemInput(
  name: name,
  categoryId: categoryId,
  roomName: roomName,
  storageName: storageName,
  description: description,
  quantity: quantity,
  purchaseDate: purchaseDate,
  warrantyExpiresOn: warrantyExpiresOn,
  expiresOn: expiresOn,
  photo: photo,
);

void main() {
  late MockItemRepository repo;
  final clock = FakeClock(DateTime(2026, 12, 14, 18));
  final item = Item(
    id: '1',
    name: 'Passport',
    quantity: 1,
    isFavorite: false,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  setUpAll(registerMockFallbacks);
  setUp(() {
    repo = MockItemRepository();
    when(() => repo.createItem(any())).thenAnswer((_) async => Success(item));
    when(() => repo.updateItem(any(), any()))
        .thenAnswer((_) async => Success(item));
    when(() => repo.deleteItem(any()))
        .thenAnswer((_) async => const Success(null));
  });

  group('validateItemInput', () {
    final today = DateTime(2026, 12, 14);

    test('a complete input is valid', () {
      expect(validateItemInput(valid().normalized(), today), isEmpty);
    });

    test('reports every broken rule at once', () {
      final errors = validateItemInput(
        const ItemInput(name: ' ', quantity: -2).normalized(),
        today,
      );
      expect(
        errors.keys,
        containsAll([
          ItemFields.name,
          ItemFields.category,
          ItemFields.room,
          ItemFields.quantity,
        ]),
      );
    });

    for (final (label, input, field) in [
      ('blank name', valid(name: '  '), ItemFields.name),
      ('81-char name', valid(name: 'x' * 81), ItemFields.name),
      ('missing category', valid(categoryId: null), ItemFields.category),
      ('missing room', valid(roomName: '   '), ItemFields.room),
      ('long room', valid(roomName: 'x' * 81), ItemFields.room),
      ('long storage', valid(storageName: 'x' * 81), ItemFields.storage),
      (
        'long description',
        valid(description: 'x' * 1001),
        ItemFields.description,
      ),
      ('negative quantity', valid(quantity: -1), ItemFields.quantity),
      (
        'future purchase',
        valid(purchaseDate: DateTime(2026, 12, 15)),
        ItemFields.purchaseDate,
      ),
      (
        'warranty before purchase',
        valid(
          purchaseDate: DateTime(2026, 5, 1),
          warrantyExpiresOn: DateTime(2026, 4, 30),
        ),
        ItemFields.warrantyExpiresOn,
      ),
    ]) {
      test('rejects $label', () {
        expect(validateItemInput(input.normalized(), today).keys, [field]);
      });
    }

    test('optional fields may be empty; past expiry is allowed', () {
      final errors = validateItemInput(
        valid(storageName: '', expiresOn: DateTime(2020)).normalized(),
        today,
      );
      expect(errors, isEmpty);
    });
  });

  group('ItemInput.normalized', () {
    test('trims text, blanks become null, dates lose time of day', () {
      final n = valid(
        name: '  Passport ',
        roomName: ' Study ',
        storageName: '   ',
        description: '  ',
        purchaseDate: DateTime(2026, 3, 1, 15, 30),
      ).normalized();
      expect(n.name, 'Passport');
      expect(n.roomName, 'Study');
      expect(n.storageName, isNull);
      expect(n.description, isNull);
      expect(n.purchaseDate, DateTime(2026, 3, 1));
    });
  });

  group('CreateItem', () {
    test('saves the normalized input', () async {
      final result = await CreateItem(repo, clock)(
        valid(name: ' Passport ', storageName: ' Desk '),
      );
      expect(result.isSuccess, isTrue);
      verify(() => repo.createItem(valid(storageName: 'Desk').normalized()))
          .called(1);
    });

    test('validation failure never reaches the repository', () async {
      final result = await CreateItem(repo, clock)(valid(roomName: null));
      expect(
        result.failureOrNull,
        isA<ValidationFailure>().having(
          (f) => f.field,
          'field',
          ItemFields.room,
        ),
      );
      verifyNever(() => repo.createItem(any()));
    });

    test('uses the clock for "today" (purchase today is fine)', () async {
      final result = await CreateItem(repo, clock)(
        valid(purchaseDate: DateTime(2026, 12, 14, 23, 59)),
      );
      expect(result.isSuccess, isTrue);
    });

    test('passes repository failures through', () async {
      when(() => repo.createItem(any()))
          .thenAnswer((_) async => const Err(StorageFailure()));
      final result = await CreateItem(repo, clock)(valid());
      expect(result.failureOrNull, isA<StorageFailure>());
    });
  });

  group('UpdateItem', () {
    test('validates before updating', () async {
      final result = await UpdateItem(repo, clock)(
        UpdateItemParams('1', valid(categoryId: null)),
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
      verifyNever(() => repo.updateItem(any(), any()));
    });

    test('forwards the photo change', () async {
      await UpdateItem(repo, clock)(
        UpdateItemParams('1', valid(photo: const RemovePhoto())),
      );
      final input =
          verify(() => repo.updateItem('1', captureAny())).captured.single
              as ItemInput;
      expect(input.photo, const RemovePhoto());
    });
  });

  test('DeleteItem delegates to the repository', () async {
    await DeleteItem(repo)('1');
    verify(() => repo.deleteItem('1')).called(1);
  });
}
