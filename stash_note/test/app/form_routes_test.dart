import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stash_note/app/routes/app_pages.dart';
import 'package:stash_note/app/routes/app_routes.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/services/photo_picker.dart';
import 'package:stash_note/core/theme/app_theme.dart';
import 'package:stash_note/core/utils/clock.dart';
import 'package:stash_note/features/categories/domain/entities/category.dart';
import 'package:stash_note/features/categories/domain/repositories/category_repository.dart';
import 'package:stash_note/features/items/domain/entities/item.dart';
import 'package:stash_note/features/items/domain/repositories/item_repository.dart';
import 'package:stash_note/features/items/presentation/controllers/item_form_controller.dart';
import 'package:stash_note/features/locations/domain/repositories/location_repository.dart';
import 'package:stash_note/features/reminders/presentation/pages/reminder_form_page.dart';
import 'package:stash_note/features/reminders/domain/repositories/notification_scheduler.dart';
import 'package:stash_note/features/reminders/domain/repositories/reminder_repository.dart';

import '../helpers/mocks.dart';
import '../helpers/reminder_fakes.dart';
import '../helpers/test_database.dart';

/// Routing with the real `AppPages` bindings. A notification tap can open
/// a form while another form of the same kind is open; each must get its
/// own controller.
void main() {
  late MockItemRepository items;

  Item item(String id) => Item(
    id: id,
    name: 'Item $id',
    quantity: 1,
    categoryId: 'docs',
    roomName: 'Room $id',
    isFavorite: false,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  setUpAll(registerMockFallbacks);

  setUp(() {
    Get.testMode = true;
    items = MockItemRepository();
    final categories = MockCategoryRepository();
    final locations = MockLocationRepository();
    final picker = MockPhotoPicker();
    final reminders = MockReminderRepository();
    when(() => items.getItem(any())).thenAnswer(
      (inv) async => Success(item(inv.positionalArguments.single as String)),
    );
    when(() => categories.getCategories()).thenAnswer(
      (_) async => const Success([Category(id: 'docs', name: 'Docs')]),
    );
    when(() => locations.getRooms()).thenAnswer((_) async => const Success([]));
    when(() => picker.recoverLostPhoto()).thenAnswer((_) async => null);
    when(() => reminders.getReminders(itemId: any(named: 'itemId')))
        .thenAnswer((_) async => const Success([]));

    Get
      ..put<ItemRepository>(items)
      ..put<CategoryRepository>(categories)
      ..put<LocationRepository>(locations)
      ..put<PhotoPicker>(picker)
      ..put<ReminderRepository>(reminders)
      ..put<NotificationScheduler>(FakeNotificationScheduler())
      ..put<Clock>(FakeClock(DateTime(2026, 12, 14, 10)));
  });
  tearDown(Get.reset);

  Future<void> pumpApp(WidgetTester t) async {
    t.view.physicalSize = const Size(420, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      GetMaterialApp(
        home: const Scaffold(body: Text('Home')),
        getPages: AppPages.pages
            .where(
              (p) =>
                  p.name == AppRoutes.itemForm ||
                  p.name == AppRoutes.reminderForm,
            )
            .toList(),
        builder: (context, child) => Localizations.override(
          context: context,
          delegates: GlobalMaterialLocalizations.delegates,
          child: Theme(
            data: AppTheme.light,
            child: ScaffoldMessenger(child: child!),
          ),
        ),
      ),
    );
  }

  Future<void> open(WidgetTester t, String id) async {
    Get.toNamed<bool>(
      AppRoutes.itemForm,
      parameters: {AppRoutes.itemIdParam: id},
    );
    await t.pumpAndSettle();
  }

  String visibleName(WidgetTester t) {
    final fields = t.widgetList<EditableText>(find.byType(EditableText));
    return fields.first.controller.text;
  }

  testWidgets('an item form opened over another shows its own item', (t) async {
    await pumpApp(t);
    await open(t, 'A');
    expect(visibleName(t), 'Item A');

    await open(t, 'B');
    expect(visibleName(t), 'Item B', reason: 'second form, second item');

    Get.back<void>();
    await t.pumpAndSettle();
    expect(visibleName(t), 'Item A', reason: 'first form untouched');
  });

  testWidgets('closing a form deletes only its own controller', (t) async {
    await pumpApp(t);
    await open(t, 'A');
    await open(t, 'B');
    Get.back<void>();
    await t.pumpAndSettle();
    Get.back<void>();
    await t.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(Get.isRegistered<ItemFormController>(), isFalse);
  });
  testWidgets('two open reminder forms have separate controllers', (t) async {
    final reminders = Get.find<ReminderRepository>() as MockReminderRepository;
    when(() => reminders.getReminder('r9')).thenAnswer(
      (_) async => Success(testReminder(id: 'r9', title: 'Renew passport')),
    );
    await pumpApp(t);

    // Item form › "Add reminder" for item A …
    Get.toNamed<bool>(
      AppRoutes.reminderForm,
      parameters: {AppRoutes.reminderItemParam: 'A'},
    );
    await t.pumpAndSettle();
    // … then a notification tap for custom reminder r9.
    Get.toNamed<bool>(
      AppRoutes.reminderForm,
      parameters: {AppRoutes.reminderIdParam: 'r9'},
    );
    await t.pumpAndSettle();

    final pages = t
        .widgetList<ReminderFormPage>(
          find.byType(ReminderFormPage, skipOffstage: false),
        )
        .toList();
    expect(pages, hasLength(2));
    expect(pages.first.controller, isNot(same(pages.last.controller)));
    expect(pages.last.controller.isEditing, isTrue);
    expect(find.text('Renew passport'), findsOneWidget);
  });
}
