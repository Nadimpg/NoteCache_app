import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/state/ui_message_mixin.dart';
import '../../../../core/state/view_state.dart';
import '../../../../core/utils/calendar_date.dart';
import '../../../../core/utils/clock.dart';
import '../../../items/domain/usecases/get_item.dart';
import '../../domain/usecases/item_date_lookup.dart' as items;
import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_input.dart';
import '../../domain/entities/scheduled_notification.dart';
import '../../domain/usecases/create_reminder.dart';
import '../../domain/usecases/reminder_rules.dart';
import '../../domain/usecases/simple_reminder_use_cases.dart';
import '../../domain/usecases/update_reminder.dart';

/// What the form knows about the reminder's item and the kinds it offers.
class ReminderFormData {
  const ReminderFormData({
    required this.kinds,
    this.itemName,
    this.warrantyDate,
    this.expiryDate,
  });

  /// Each kind the type selector shows, with why it can't be picked
  /// (`null` = available).
  final Map<ReminderKind, String?> kinds;
  final String? itemName;
  final DateTime? warrantyDate;
  final DateTime? expiryDate;

  /// More than one kind to choose from: show the type selector.
  bool get canChooseKind => kinds.length > 1;
}

/// Create / edit a reminder.
///
/// Modes: edit (reminder id), new for an item (item id: warranty, expiry
/// or custom), or new custom reminder (neither).
class ReminderFormController extends GetxController with UiMessageMixin {
  ReminderFormController({
    required this._getReminder,
    required this._getReminders,
    required this._getItem,
    required this._createReminder,
    required this._updateReminder,
    required this._deleteReminder,
    required this._requestPermission,
    required this._clock,
    this._reminderId,
    this._itemId,
  });

  final GetReminder _getReminder;
  final GetReminders _getReminders;
  final GetItem _getItem;
  final CreateReminder _createReminder;
  final UpdateReminder _updateReminder;
  final DeleteReminder _deleteReminder;
  final RequestNotificationPermission _requestPermission;
  final Clock _clock;
  final String? _reminderId;
  String? _itemId;

  final titleController = TextEditingController();
  final loadState = Rx<ViewState<ReminderFormData>>(const ViewLoading());
  final kind = ReminderKind.custom.obs;
  final customDate = Rxn<DateTime>();
  final leadDays = 0.obs;
  final minuteOfDay = ReminderInput.defaultMinuteOfDay.obs;
  final isEnabled = true.obs;
  final isSaving = false.obs;
  final isDeleting = false.obs;
  final fieldErrors = <String, String>{}.obs;

  ReminderFormData _data = const ReminderFormData(kinds: {});
  ReminderInput _initialInput = const ReminderInput(kind: ReminderKind.custom);
  bool _submitted = false;

  bool get isEditing => _reminderId != null;

  bool get isBusy => isSaving.value || isDeleting.value;

  DateTime get today => CalendarDate.dateOnly(_clock.now());

  /// The item date the current kind follows (`null` for custom).
  DateTime? get itemDate => switch (kind.value) {
    ReminderKind.warranty => _data.warrantyDate,
    ReminderKind.expiry => _data.expiryDate,
    ReminderKind.custom => null,
  };

  String? get itemName => _data.itemName;

  /// When the reminder will go off with the current values (local time).
  DateTime? get previewFireAt =>
      reminderPreview(_currentInput().normalized(), itemDate: itemDate).fireAt;

  /// The current values point at a moment that has already passed.
  bool get isPreviewPast {
    final at = previewFireAt;
    return at != null && !at.isAfter(_clock.now());
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  @override
  void onClose() {
    titleController.dispose();
    super.onClose();
  }

  Future<void> load() async {
    loadState.value = const ViewLoading();
    final result = await (_reminderId != null ? _loadExisting() : _loadNew());
    switch (result) {
      case Success(:final value):
        _data = value;
        _initialInput = _currentInput();
        loadState.value = ViewSuccess(value);
      case Err(:final failure):
        loadState.value = ViewError(failure);
    }
  }

  Future<Result<ReminderFormData>> _loadExisting() async {
    switch (await _getReminder(_reminderId!)) {
      case Success(value: final r):
        _itemId = r.itemId;
        kind.value = r.kind;
        titleController.text = r.title ?? '';
        customDate.value = r.customDate;
        leadDays.value = r.leadDays;
        minuteOfDay.value = r.minuteOfDay;
        isEnabled.value = r.isEnabled;
        return Success(
          ReminderFormData(
            kinds: {r.kind: null},
            itemName: r.itemName,
            warrantyDate: r.kind == ReminderKind.warranty ? r.itemDate : null,
            expiryDate: r.kind == ReminderKind.expiry ? r.itemDate : null,
          ),
        );
      case Err(:final failure):
        return Err(failure);
    }
  }

  Future<Result<ReminderFormData>> _loadNew() async {
    final itemId = _itemId;
    if (itemId == null) {
      return const Success(
        ReminderFormData(kinds: {ReminderKind.custom: null}),
      );
    }
    final (item, existing) = await (
      _getItem(itemId),
      _getReminders(itemId: itemId),
    ).wait;
    if (item case Err(:final failure)) return Err(failure);
    if (existing case Err(:final failure)) return Err(failure);
    final value = item.valueOrNull!;
    final taken = {for (final r in existing.valueOrNull!) r.kind};

    String? reason(ReminderKind k) {
      if (taken.contains(k)) return 'Already set';
      if (items.itemDateFor(k, value) == null) return 'No date';
      return null;
    }

    final kinds = {
      ReminderKind.warranty: reason(ReminderKind.warranty),
      ReminderKind.expiry: reason(ReminderKind.expiry),
      ReminderKind.custom: null,
    };
    kind.value = kinds.entries.firstWhere((e) => e.value == null).key;
    return Success(
      ReminderFormData(
        kinds: kinds,
        itemName: value.name,
        warrantyDate: value.warrantyExpiresOn,
        expiryDate: value.expiresOn,
      ),
    );
  }

  // ─── Field changes ──────────────────────────────────────────────────

  void onFieldChanged() {
    if (_submitted) _revalidate();
  }

  void selectKind(ReminderKind value) {
    if (_data.kinds[value] != null) return;
    kind.value = value;
    fieldErrors.clear();
    onFieldChanged();
  }

  void setCustomDate(DateTime? value) {
    customDate.value = value;
    onFieldChanged();
  }

  void setLeadDays(int value) {
    leadDays.value = value;
    onFieldChanged();
  }

  void setTime({required int hour, required int minute}) {
    minuteOfDay.value = hour * 60 + minute;
    onFieldChanged();
  }

  void setEnabled(bool value) {
    isEnabled.value = value;
    onFieldChanged();
  }

  // ─── Save / delete ──────────────────────────────────────────────────

  ReminderInput _currentInput() => ReminderInput(
    kind: kind.value,
    itemId: _itemId,
    title: titleController.text,
    customDate: customDate.value,
    leadDays: leadDays.value,
    minuteOfDay: minuteOfDay.value,
    isEnabled: isEnabled.value,
  );

  bool get hasUnsavedChanges =>
      loadState.value is ViewSuccess &&
      _currentInput().normalized() != _initialInput.normalized();

  bool _revalidate() {
    final errors = validateReminderInput(
      _currentInput().normalized(),
      now: _clock.now(),
      itemDate: itemDate,
    );
    fieldErrors.assignAll(errors);
    return errors.isEmpty;
  }

  String? errorFor(String field) => fieldErrors[field];

  Future<void> save() async {
    if (isBusy) return;
    _submitted = true;
    if (!_revalidate()) {
      showMessage('Please check the highlighted fields.');
      return;
    }

    isSaving.value = true;
    final input = _currentInput();
    // Ask while the user is turning on something that notifies (Android
    // 13+). The reminder is saved either way.
    final permission = input.isEnabled
        ? await _requestPermission()
        : NotificationPermission.granted;
    final result = switch (_reminderId) {
      final id? => await _updateReminder(UpdateReminderParams(id, input)),
      null => await _createReminder(input),
    };
    isSaving.value = false;

    switch (result) {
      case Success():
        showMessage(
          permission == NotificationPermission.denied
              ? 'Reminder saved, but notifications are off. Allow them on '
                    'the Reminders screen.'
              : 'Reminder saved',
        );
        Get.back(result: true);
      case Err(failure: ValidationFailure(:final field, :final message)):
        fieldErrors[field] = message;
        showMessage(message);
      case Err(:final failure):
        showMessage(failure.message);
    }
  }

  /// Deletes the reminder and (via sync) its notification. The page
  /// confirms first.
  Future<void> delete() async {
    final id = _reminderId;
    if (id == null || isBusy) return;
    isDeleting.value = true;
    final result = await _deleteReminder(id);
    isDeleting.value = false;
    switch (result) {
      case Success():
        showMessage('Reminder deleted');
        Get.back(result: true);
      case Err(:final failure):
        showMessage(failure.message);
    }
  }

  void discard() => Get.back(result: false);

  static String? reminderIdFromRoute() =>
      Get.parameters[AppRoutes.reminderIdParam];

  static String? itemIdFromRoute() =>
      Get.parameters[AppRoutes.reminderItemParam];
}
