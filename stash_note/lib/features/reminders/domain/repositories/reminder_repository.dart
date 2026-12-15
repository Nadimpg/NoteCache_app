import '../../../../core/error/result.dart';
import '../entities/reminder.dart';
import '../entities/reminder_input.dart';

abstract interface class ReminderRepository {
  /// Fires after every successful reminder write.
  Stream<void> get changes;

  /// Data was changed outside this repository (a backup restore): emit
  /// on [changes] so screens reload.
  void notifyExternalChange();

  /// All reminders, or only those of [itemId].
  Future<Result<List<Reminder>>> getReminders({String? itemId});

  Future<Result<Reminder>> getReminder(String id);

  /// `ConflictFailure` if the item already has a reminder of this kind.
  Future<Result<Reminder>> createReminder(ReminderInput input);

  /// Kind and item cannot change; other fields are replaced.
  Future<Result<Reminder>> updateReminder(String id, ReminderInput input);

  Future<Result<void>> setEnabled(String id, {required bool isEnabled});

  Future<Result<void>> deleteReminder(String id);
}
