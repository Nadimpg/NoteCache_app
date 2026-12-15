import 'dart:async';

import '../../../../core/error/failures.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/result.dart';
import '../../../../core/services/logger_service.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_input.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../datasources/reminder_local_data_source.dart';

/// App-wide singleton so the reminder coordinator and screens share one
/// [changes] stream.
class ReminderRepositoryImpl implements ReminderRepository {
  ReminderRepositoryImpl(this._source, this._logger);

  final ReminderLocalDataSource _source;
  final LoggerService _logger;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  void notifyExternalChange() => _changes.add(null);

  static const _notFound = NotFoundFailure('This reminder no longer exists.');

  Future<Result<T>> _read<T>(Future<T> Function() action) async =>
      _reminderNotFound(await guard(action, logger: _logger));

  static Result<T> _reminderNotFound<T>(Result<T> result) => switch (result) {
    Err(failure: NotFoundFailure()) => const Err(_notFound),
    _ => result,
  };

  Future<Result<T>> _write<T>(
    Future<T> Function() action, {
    String conflictMessage = 'This reminder conflicts with another one.',
  }) async {
    final result = _reminderNotFound(
      await guard(action, logger: _logger, conflictMessage: conflictMessage),
    );
    if (result.isSuccess) _changes.add(null);
    return result;
  }

  @override
  Future<Result<List<Reminder>>> getReminders({String? itemId}) =>
      _read(() => _source.getReminders(itemId: itemId));

  @override
  Future<Result<Reminder>> getReminder(String id) =>
      _read(() => _source.getReminder(id));

  @override
  Future<Result<Reminder>> createReminder(ReminderInput input) => _write(
    () => _source.createReminder(input),
    conflictMessage: switch (input.kind) {
      ReminderKind.warranty =>
        'This item already has a warranty reminder. Edit that one instead.',
      ReminderKind.expiry =>
        'This item already has an expiry reminder. Edit that one instead.',
      ReminderKind.custom => 'The item for this reminder no longer exists.',
    },
  );

  @override
  Future<Result<Reminder>> updateReminder(String id, ReminderInput input) =>
      _write(() => _source.updateReminder(id, input));

  @override
  Future<Result<void>> setEnabled(String id, {required bool isEnabled}) =>
      _write(() => _source.setEnabled(id, isEnabled: isEnabled));

  @override
  Future<Result<void>> deleteReminder(String id) =>
      _write(() => _source.deleteReminder(id));
}
