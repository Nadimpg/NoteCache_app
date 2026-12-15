import 'dart:async';

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/state/ui_message_mixin.dart';
import '../../../../core/state/view_state.dart';
import '../../../../core/utils/calendar_date.dart';
import '../../../../core/utils/clock.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/usecases/get_categories.dart';
import '../../../locations/domain/entities/room.dart';
import '../../../locations/domain/usecases/get_rooms.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/item_input.dart';
import '../../domain/entities/photo_change.dart';
import '../../domain/usecases/create_item.dart';
import '../../domain/usecases/delete_item.dart';
import '../../domain/usecases/get_item.dart';
import '../../domain/usecases/item_input_rules.dart';
import '../../domain/usecases/update_item.dart';

/// Choices the form needs before it can be shown.
class ItemFormData {
  const ItemFormData({required this.categories, required this.rooms});

  final List<Category> categories;
  final List<Room> rooms;
}

/// Add / edit item form. Edit mode when created with an item id.
/// Shown when a photo picked before Android closed the app is restored.
const recoveredPhotoMessage =
    'Added the photo you picked before StashNote closed. Remove it if it '
    'isn’t for this item.';

class ItemFormController extends GetxController with UiMessageMixin {
  ItemFormController({
    required this._getCategories,
    required this._getRooms,
    required this._getItem,
    required this._createItem,
    required this._updateItem,
    required this._deleteItem,
    required this._photoPicker,
    required this._clock,
    this._itemId,
  });

  final GetCategories _getCategories;
  final GetRooms _getRooms;
  final GetItem _getItem;
  final CreateItem _createItem;
  final UpdateItem _updateItem;
  final DeleteItem _deleteItem;
  final PhotoPicker _photoPicker;
  final Clock _clock;
  final String? _itemId;

  final nameController = TextEditingController();
  final quantityController = TextEditingController(text: '1');
  final notesController = TextEditingController();
  final roomController = TextEditingController();
  final storageController = TextEditingController();
  final roomFocus = FocusNode();
  final storageFocus = FocusNode();

  final loadState = Rx<ViewState<ItemFormData>>(const ViewLoading());
  final selectedCategoryId = RxnString();
  final isFavorite = false.obs;
  final purchaseDate = Rxn<DateTime>();
  final warrantyExpiresOn = Rxn<DateTime>();
  final expiresOn = Rxn<DateTime>();
  final isSaving = false.obs;
  final isDeleting = false.obs;

  /// Photo already saved with the item (absolute path).
  final _savedPhotoPath = RxnString();

  /// Newly picked photo, not yet saved.
  final _pendingPhotoPath = RxnString();
  final _photoRemoved = false.obs;

  /// Validation messages by field ([ItemFields]).
  final fieldErrors = <String, String>{}.obs;

  /// Fields in the order the form shows them, for [revealRequests].
  static const fieldOrder = [
    ItemFields.name,
    ItemFields.category,
    ItemFields.room,
    ItemFields.storage,
    ItemFields.quantity,
    ItemFields.description,
    ItemFields.purchaseDate,
    ItemFields.warrantyExpiresOn,
  ];

  final _revealRequests = StreamController<String>.broadcast();

  /// After a failed save: the first invalid field, which the page scrolls
  /// into view (the errors may be off-screen).
  Stream<String> get revealRequests => _revealRequests.stream;

  void _revealFirstError() {
    final field = fieldOrder.where(fieldErrors.containsKey).firstOrNull;
    if (field != null && !_revealRequests.isClosed) {
      _revealRequests.add(field);
    }
  }

  ItemInput _initialInput = const ItemInput(name: '');
  bool _submitted = false;
  List<Room> _rooms = const [];

  bool get isEditing => _itemId != null;

  bool get isBusy => isSaving.value || isDeleting.value;

  /// The photo to display right now (pending, saved, or none).
  String? get photoPath =>
      _pendingPhotoPath.value ??
      (_photoRemoved.value ? null : _savedPhotoPath.value);

  DateTime get today => CalendarDate.dateOnly(_clock.now());

  @override
  void onInit() {
    super.onInit();
    unawaited(_start());
  }

  Future<void> _start() async {
    await load();
    // After load, so the recovered photo counts as an unsaved change (Back
    // asks before dropping it) rather than as the form's starting state.
    if (loadState.value is ViewSuccess) await _recoverLostPhoto();
  }

  @override
  void onClose() {
    nameController.dispose();
    quantityController.dispose();
    notesController.dispose();
    roomController.dispose();
    storageController.dispose();
    roomFocus.dispose();
    storageFocus.dispose();
    _revealRequests.close();
    super.onClose();
  }

  Future<void> load() async {
    loadState.value = const ViewLoading();
    final (categories, rooms) = await (_getCategories(), _getRooms()).wait;
    for (final Result<Object?> r in [categories, rooms]) {
      if (r case Err(:final failure)) {
        loadState.value = ViewError(failure);
        return;
      }
    }
    if (_itemId case final id?) {
      switch (await _getItem(id)) {
        case Success(:final value):
          _fill(value);
        case Err(:final failure):
          loadState.value = ViewError(failure);
          return;
      }
    }
    _rooms = rooms.valueOrNull!;
    _initialInput = _currentInput();
    loadState.value = ViewSuccess(
      ItemFormData(categories: categories.valueOrNull!, rooms: _rooms),
    );
  }

  void _fill(Item item) {
    nameController.text = item.name;
    quantityController.text = '${item.quantity}';
    notesController.text = item.description ?? '';
    roomController.text = item.roomName ?? '';
    storageController.text = item.storageName ?? '';
    selectedCategoryId.value = item.categoryId;
    isFavorite.value = item.isFavorite;
    purchaseDate.value = item.purchaseDate;
    warrantyExpiresOn.value = item.warrantyExpiresOn;
    expiresOn.value = item.expiresOn;
    _savedPhotoPath.value = item.photoPath;
  }

  Future<void> _recoverLostPhoto() async {
    final path = await _photoPicker.recoverLostPhoto();
    if (path == null || isClosed) return;
    // Android closed StashNote while the camera or photo picker was open.
    // The photo isn't tied to an item, so say so instead of silently
    // attaching it to whichever form opens next.
    _pendingPhotoPath.value = path;
    _photoRemoved.value = false;
    showMessage(recoveredPhotoMessage);
  }

  // ─── Suggestions ────────────────────────────────────────────────────

  List<String> roomSuggestions(String text) =>
      _match(_rooms.map((r) => r.name), text);

  List<String> storageSuggestions(String text) {
    final room = roomController.text.trim().toLowerCase();
    final spots = _rooms
        .where((r) => r.name.toLowerCase() == room)
        .expand((r) => r.storageSpots);
    return _match(spots, text);
  }

  static List<String> _match(Iterable<String> values, String text) {
    final query = text.trim().toLowerCase();
    return values
        .where(
          (v) => v.toLowerCase().contains(query) && v.toLowerCase() != query,
        )
        .take(8)
        .toList();
  }

  // ─── Field changes ──────────────────────────────────────────────────

  void onFieldChanged() {
    if (_submitted) _revalidate();
  }

  void selectCategory(String? id) {
    selectedCategoryId.value = id;
    onFieldChanged();
  }

  void toggleFavorite(bool value) => isFavorite.value = value;

  void setPurchaseDate(DateTime? value) {
    purchaseDate.value = value;
    onFieldChanged();
  }

  void setWarrantyExpiry(DateTime? value) {
    warrantyExpiresOn.value = value;
    onFieldChanged();
  }

  void setExpiry(DateTime? value) => expiresOn.value = value;

  /// Steps the quantity by [delta], never below zero.
  void changeQuantity(int delta) {
    final current = int.tryParse(quantityController.text.trim()) ?? 0;
    quantityController.text = '${(current + delta).clamp(0, 99999)}';
    onFieldChanged();
  }

  Future<void> pickPhoto(PhotoSource source) async {
    switch (await _photoPicker.pick(source)) {
      case Success(value: final path?):
        _pendingPhotoPath.value = path;
        _photoRemoved.value = false;
      case Success():
        break; // cancelled
      case Err(:final failure):
        showMessage(failure.message);
    }
  }

  void removePhoto() {
    _pendingPhotoPath.value = null;
    _photoRemoved.value = _savedPhotoPath.value != null;
  }

  // ─── Save / delete ──────────────────────────────────────────────────

  PhotoChange get _photoChange {
    if (_pendingPhotoPath.value case final path?) return ReplacePhoto(path);
    if (_photoRemoved.value) return const RemovePhoto();
    return const KeepPhoto();
  }

  ItemInput _currentInput() => ItemInput(
    name: nameController.text,
    description: notesController.text,
    quantity: int.tryParse(quantityController.text.trim()) ?? -1,
    categoryId: selectedCategoryId.value,
    roomName: roomController.text,
    storageName: storageController.text,
    purchaseDate: purchaseDate.value,
    warrantyExpiresOn: warrantyExpiresOn.value,
    expiresOn: expiresOn.value,
    isFavorite: isFavorite.value,
    photo: _photoChange,
  );

  bool get hasUnsavedChanges =>
      loadState.value is ViewSuccess &&
      _currentInput().normalized() != _initialInput.normalized();

  bool _revalidate() {
    final errors = validateItemInput(_currentInput().normalized(), today);
    fieldErrors.assignAll(errors);
    return errors.isEmpty;
  }

  String? errorFor(String field) => fieldErrors[field];

  Future<void> save() async {
    if (isBusy) return;
    _submitted = true;
    if (!_revalidate()) {
      showMessage('Please check the highlighted fields.');
      _revealFirstError();
      return;
    }

    isSaving.value = true;
    final input = _currentInput();
    final result = switch (_itemId) {
      final id? => await _updateItem(UpdateItemParams(id, input)),
      null => await _createItem(input),
    };
    isSaving.value = false;

    switch (result) {
      case Success():
        // The root ScaffoldMessenger keeps this visible after the pop.
        showMessage(isEditing ? 'Changes saved' : 'Item saved');
        Get.back(result: true);
      case Err(failure: ValidationFailure(:final field, :final message)):
        fieldErrors[field] = message;
        showMessage(message);
        _revealFirstError();
      case Err(:final failure):
        showMessage(failure.message);
    }
  }

  /// Deletes the item being edited. The page confirms first.
  Future<void> delete() async {
    final id = _itemId;
    if (id == null || isBusy) return;
    isDeleting.value = true;
    final result = await _deleteItem(id);
    isDeleting.value = false;
    switch (result) {
      case Success():
        showMessage('Item deleted');
        Get.back(result: true);
      case Err(:final failure):
        showMessage(failure.message);
    }
  }

  /// Opens a new reminder for the item being edited. The reminder form
  /// reads the item's saved dates, so unsaved edits must be saved first.
  void addReminder() {
    final id = _itemId;
    if (id == null) return;
    if (hasUnsavedChanges) {
      showMessage('Save your changes first, then add a reminder.');
      return;
    }
    Get.toNamed<bool>(
      AppRoutes.reminderForm,
      parameters: {AppRoutes.reminderItemParam: id},
    );
  }

  /// Leaves the form without saving.
  void discard() => Get.back(result: false);

  static String? itemIdFromRoute() => Get.parameters[AppRoutes.itemIdParam];
}
