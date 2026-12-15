import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/error/failures.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/services/photo_picker.dart';
import 'package:stash_note/core/state/view_state.dart';
import 'package:stash_note/features/categories/domain/entities/category.dart';
import 'package:stash_note/features/categories/domain/usecases/get_categories.dart';
import 'package:stash_note/features/items/domain/entities/item.dart';
import 'package:stash_note/features/items/domain/entities/item_input.dart';
import 'package:stash_note/features/items/domain/entities/photo_change.dart';
import 'package:stash_note/features/items/domain/usecases/create_item.dart';
import 'package:stash_note/features/items/domain/usecases/delete_item.dart';
import 'package:stash_note/features/items/domain/usecases/get_item.dart';
import 'package:stash_note/features/items/domain/usecases/item_input_rules.dart';
import 'package:stash_note/features/items/domain/usecases/update_item.dart';
import 'package:stash_note/features/items/presentation/controllers/item_form_controller.dart';
import 'package:stash_note/features/locations/domain/entities/room.dart';
import 'package:stash_note/features/locations/domain/usecases/get_rooms.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/test_database.dart';

void main() {
  late MockItemRepository items;
  late MockCategoryRepository categories;
  late MockLocationRepository locations;
  late MockPhotoPicker picker;
  late List<String> messages;

  const docs = Category(id: 'docs', name: 'Documents');
  const rooms = [
    Room(id: 'r1', name: 'Bedroom', storageSpots: ['Wardrobe', 'Drawer']),
    Room(id: 'r2', name: 'Garage'),
  ];
  final saved = Item(
    id: 'item-1',
    name: 'Passport',
    quantity: 1,
    categoryId: 'docs',
    roomName: 'Bedroom',
    storageName: 'Drawer',
    photoPath: '/docs/images/items/a.jpg',
    isFavorite: true,
    purchaseDate: DateTime(2024, 5, 1),
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  setUpAll(registerMockFallbacks);

  setUp(() {
    Get.testMode = true;
    items = MockItemRepository();
    categories = MockCategoryRepository();
    locations = MockLocationRepository();
    picker = MockPhotoPicker();
    messages = [];
    when(() => categories.getCategories())
        .thenAnswer((_) async => const Success([docs]));
    when(() => locations.getRooms())
        .thenAnswer((_) async => const Success(rooms));
    when(() => picker.recoverLostPhoto()).thenAnswer((_) async => null);
    when(() => items.getItem(any())).thenAnswer((_) async => Success(saved));
    when(() => items.createItem(any())).thenAnswer((_) async => Success(saved));
    when(() => items.updateItem(any(), any()))
        .thenAnswer((_) async => Success(saved));
    when(() => items.deleteItem(any()))
        .thenAnswer((_) async => const Success(null));
  });
  tearDown(Get.reset);

  Future<ItemFormController> build({String? itemId}) async {
    final clock = FakeClock(DateTime(2026, 12, 14, 10));
    final controller = Get.put(
      ItemFormController(
        getCategories: GetCategories(categories),
        getRooms: GetRooms(locations),
        getItem: GetItem(items),
        createItem: CreateItem(items, clock),
        updateItem: UpdateItem(items, clock),
        deleteItem: DeleteItem(items),
        photoPicker: picker,
        clock: clock,
        itemId: itemId,
      ),
    );
    controller.messages.listen(messages.add);
    while (controller.loadState.value is ViewLoading) {
      await Future<void>.delayed(Duration.zero);
    }
    return controller;
  }

  /// Messages arrive on a broadcast stream, one event-loop turn later.
  Future<String?> lastMessage() async {
    await Future<void>.delayed(Duration.zero);
    return messages.isEmpty ? null : messages.last;
  }

  void fillValid(ItemFormController c) {
    c.nameController.text = 'Passport';
    c.selectCategory('docs');
    c.roomController.text = 'Bedroom';
  }

  ItemInput capturedCreate() =>
      verify(() => items.createItem(captureAny())).captured.single as ItemInput;

  group('add mode', () {
    test('loads categories and rooms', () async {
      final c = await build();
      final data = (c.loadState.value as ViewSuccess<ItemFormData>).data;
      expect(data.categories, [docs]);
      expect(data.rooms, rooms);
      expect(c.isEditing, isFalse);
      expect(c.hasUnsavedChanges, isFalse);
    });

    test('a load failure shows the error state', () async {
      when(() => locations.getRooms())
          .thenAnswer((_) async => const Err(DatabaseFailure()));
      final c = await build();
      expect(c.loadState.value, isA<ViewError<ItemFormData>>());
    });

    test('saving an empty form shows field errors, saves nothing', () async {
      final c = await build();
      await c.save();
      expect(
        c.fieldErrors.keys,
        containsAll([ItemFields.name, ItemFields.category, ItemFields.room]),
      );
      expect(await lastMessage(), 'Please check the highlighted fields.');
      verifyNever(() => items.createItem(any()));
    });

    test('a failed save asks the page to reveal the first invalid field, '
        'in form order', () async {
      final c = await build();
      final revealed = <String>[];
      c.revealRequests.listen(revealed.add);

      await c.save(); // name, category and room are all missing
      c.nameController.text = 'Passport';
      c.selectCategory('docs');
      c.setPurchaseDate(DateTime(2026, 12, 15)); // future, and below room
      await c.save();
      await Future<void>.delayed(Duration.zero);

      expect(revealed, [ItemFields.name, ItemFields.room]);
    });

    test('errors clear live after the first submit', () async {
      final c = await build();
      await c.save();
      c.nameController.text = 'Passport';
      c.onFieldChanged();
      expect(c.errorFor(ItemFields.name), isNull);
      expect(c.errorFor(ItemFields.room), isNotNull);
    });

    test('no live validation before the first submit', () async {
      final c = await build();
      c.nameController.text = '';
      c.onFieldChanged();
      expect(c.fieldErrors, isEmpty);
    });

    test('a valid form creates the item and reports success', () async {
      final c = await build();
      fillValid(c);
      c.storageController.text = ' Drawer ';
      c.setPurchaseDate(DateTime(2024, 5, 1));
      await c.save();
      final input = capturedCreate();
      expect(input.name, 'Passport');
      expect(input.categoryId, 'docs');
      expect(input.roomName, 'Bedroom');
      expect(input.storageName, 'Drawer');
      expect(input.purchaseDate, DateTime(2024, 5, 1));
      expect(input.photo, const KeepPhoto());
      expect(await lastMessage(), 'Item saved');
      expect(c.isSaving.value, isFalse);
    });

    test('future purchase date is rejected', () async {
      final c = await build();
      fillValid(c);
      c.setPurchaseDate(DateTime(2026, 12, 15));
      await c.save();
      expect(c.errorFor(ItemFields.purchaseDate), isNotNull);
      verifyNever(() => items.createItem(any()));
    });

    test('a repository failure keeps the input and shows it', () async {
      when(() => items.createItem(any()))
          .thenAnswer((_) async => const Err(StorageFailure()));
      final c = await build();
      fillValid(c);
      await c.save();
      expect(await lastMessage(), const StorageFailure().message);
      expect(c.nameController.text, 'Passport');
    });

    test('picked photo is saved as ReplacePhoto', () async {
      when(() => picker.pick(PhotoSource.gallery))
          .thenAnswer((_) async => const Success('/cache/p.jpg'));
      final c = await build();
      fillValid(c);
      await c.pickPhoto(PhotoSource.gallery);
      expect(c.photoPath, '/cache/p.jpg');
      await c.save();
      expect(capturedCreate().photo, const ReplacePhoto('/cache/p.jpg'));
    });

    test('cancelled pick changes nothing; picker error is shown', () async {
      final c = await build();
      when(() => picker.pick(any()))
          .thenAnswer((_) async => const Success(null));
      await c.pickPhoto(PhotoSource.camera);
      expect(c.photoPath, isNull);
      expect(await lastMessage(), isNull);

      when(() => picker.pick(any())).thenAnswer(
        (_) async => const Err(StorageFailure('Camera unavailable')),
      );
      await c.pickPhoto(PhotoSource.camera);
      expect(await lastMessage(), 'Camera unavailable');
    });

    test('a photo lost to process death is recovered, with a notice', () async {
      when(() => picker.recoverLostPhoto())
          .thenAnswer((_) async => '/lost.jpg');
      final c = await build();
      await Future<void>.delayed(Duration.zero);
      expect(c.photoPath, '/lost.jpg');
      expect(await lastMessage(), recoveredPhotoMessage);
    });

    test('a recovered photo is an unsaved change, even when recovery wins '
        'the race with loading', () async {
      // Recovery answers at once; loading the item takes longer.
      when(() => picker.recoverLostPhoto())
          .thenAnswer((_) async => '/lost.jpg');
      when(() => items.getItem(any())).thenAnswer((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return Success(saved);
      });
      final c = await build(itemId: 'item-1');
      await Future<void>.delayed(Duration.zero);
      expect(c.photoPath, '/lost.jpg');
      expect(
        c.hasUnsavedChanges,
        isTrue,
        reason: 'Back must ask before dropping the recovered photo',
      );
    });

    test('no recovery when the form failed to load', () async {
      when(() => picker.recoverLostPhoto())
          .thenAnswer((_) async => '/lost.jpg');
      when(() => categories.getCategories())
          .thenAnswer((_) async => const Err(DatabaseFailure()));
      await build();
      await Future<void>.delayed(Duration.zero);
      verifyNever(() => picker.recoverLostPhoto());
    });

    test('suggestions: rooms, then spots of the typed room', () async {
      final c = await build();
      expect(c.roomSuggestions('ga'), ['Garage']);
      expect(c.roomSuggestions(''), ['Bedroom', 'Garage']);
      c.roomController.text = 'bedroom';
      expect(c.storageSuggestions(''), ['Wardrobe', 'Drawer']);
      expect(c.storageSuggestions('draw'), ['Drawer']);
      c.roomController.text = 'Attic';
      expect(c.storageSuggestions(''), isEmpty);
    });

    test('quantity stepper never goes below zero', () async {
      final c = await build();
      c.changeQuantity(-1);
      c.changeQuantity(-1);
      expect(c.quantityController.text, '0');
      c.changeQuantity(3);
      expect(c.quantityController.text, '3');
    });

    test('typing marks the form as changed', () async {
      final c = await build();
      c.nameController.text = 'x';
      expect(c.hasUnsavedChanges, isTrue);
    });
  });

  group('edit mode', () {
    test('fills the form from the saved item', () async {
      final c = await build(itemId: 'item-1');
      expect(c.isEditing, isTrue);
      expect(c.nameController.text, 'Passport');
      expect(c.roomController.text, 'Bedroom');
      expect(c.storageController.text, 'Drawer');
      expect(c.selectedCategoryId.value, 'docs');
      expect(c.isFavorite.value, isTrue);
      expect(c.purchaseDate.value, DateTime(2024, 5, 1));
      expect(c.photoPath, saved.photoPath);
      expect(c.hasUnsavedChanges, isFalse);
    });

    test('missing item shows the error state', () async {
      when(() => items.getItem(any()))
          .thenAnswer((_) async => const Err(NotFoundFailure()));
      final c = await build(itemId: 'gone');
      expect(c.loadState.value, isA<ViewError<ItemFormData>>());
    });

    test('saving updates the item with KeepPhoto', () async {
      final c = await build(itemId: 'item-1');
      c.nameController.text = 'Old passport';
      await c.save();
      final input =
          verify(() => items.updateItem('item-1', captureAny())).captured.single
              as ItemInput;
      expect(input.name, 'Old passport');
      expect(input.photo, const KeepPhoto());
      expect(await lastMessage(), 'Changes saved');
    });

    test('removing the saved photo sends RemovePhoto', () async {
      final c = await build(itemId: 'item-1');
      c.removePhoto();
      expect(c.photoPath, isNull);
      expect(c.hasUnsavedChanges, isTrue);
      await c.save();
      final input =
          verify(() => items.updateItem(any(), captureAny())).captured.single
              as ItemInput;
      expect(input.photo, const RemovePhoto());
    });

    test('removing after picking clears both new and saved photo', () async {
      when(() => picker.pick(any()))
          .thenAnswer((_) async => const Success('/cache/new.jpg'));
      final c = await build(itemId: 'item-1');
      await c.pickPhoto(PhotoSource.gallery);
      c.removePhoto();
      expect(c.photoPath, isNull);
    });

    test('delete calls the repository and reports success', () async {
      final c = await build(itemId: 'item-1');
      await c.delete();
      verify(() => items.deleteItem('item-1')).called(1);
      expect(await lastMessage(), 'Item deleted');
    });

    test('delete failure is shown', () async {
      when(() => items.deleteItem(any()))
          .thenAnswer((_) async => const Err(DatabaseFailure()));
      final c = await build(itemId: 'item-1');
      await c.delete();
      expect(await lastMessage(), const DatabaseFailure().message);
      expect(c.isDeleting.value, isFalse);
    });
  });

  test('delete does nothing in add mode', () async {
    final c = await build();
    await c.delete();
    verifyNever(() => items.deleteItem(any()));
  });
}
