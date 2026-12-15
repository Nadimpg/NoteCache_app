import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/db_errors.dart';
import '../../../../core/database/tables.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/reminder_input.dart';
import '../models/reminder_model.dart';

class ReminderLocalDataSource {
  const ReminderLocalDataSource(this._database, this._ids, this._clock);

  final AppDatabase _database;
  final IdGenerator _ids;
  final Clock _clock;

  Database get _db => _database.db;

  Future<List<Reminder>> getReminders({String? itemId}) => runDb(() async {
    final rows = await _db.rawQuery(
      '''
      SELECT ${ReminderModel.columns}
      FROM ${Tables.reminders} r ${ReminderModel.joins}
      ${itemId == null ? '' : 'WHERE r.${ReminderCols.itemId} = ?'}
      ORDER BY r.${Cols.createdAt}, r.${ReminderCols.notificationId}
    ''',
      [?itemId],
    );
    return rows.map(ReminderModel.fromMap).toList();
  });

  Future<Reminder> getReminder(String id) => runDb(() => _get(_db, id));

  Future<Reminder> _get(DatabaseExecutor db, String id) async {
    final rows = await db.rawQuery(
      '''
      SELECT ${ReminderModel.columns}
      FROM ${Tables.reminders} r ${ReminderModel.joins}
      WHERE r.${Cols.id} = ?
    ''',
      [id],
    );
    if (rows.isEmpty) throw RecordNotFoundException('Reminder $id not found');
    return ReminderModel.fromMap(rows.single);
  }

  /// Inserts with the next free notification id (in one transaction, so
  /// ids never collide).
  Future<Reminder> createReminder(ReminderInput input) => runDb(
    () => _db.transaction((txn) async {
      final next = await txn.rawQuery(
        'SELECT IFNULL(MAX(${ReminderCols.notificationId}), 0) + 1 AS n '
        'FROM ${Tables.reminders}',
      );
      final id = _ids.newId();
      final now = _clock.now().millisecondsSinceEpoch;
      await txn.insert(Tables.reminders, {
        Cols.id: id,
        ReminderCols.notificationId: next.single['n']! as int,
        ReminderCols.kind: input.kind.name,
        ReminderCols.itemId: input.itemId,
        ...ReminderModel.editableFields(input),
        Cols.createdAt: now,
        Cols.updatedAt: now,
      });
      return _get(txn, id);
    }),
  );

  Future<Reminder> updateReminder(String id, ReminderInput input) => runDb(
    () => _db.transaction((txn) async {
      final count = await txn.update(
        Tables.reminders,
        {
          ...ReminderModel.editableFields(input),
          Cols.updatedAt: _clock.now().millisecondsSinceEpoch,
        },
        where: '${Cols.id} = ?',
        whereArgs: [id],
      );
      if (count == 0) throw RecordNotFoundException('Reminder $id not found');
      return _get(txn, id);
    }),
  );

  Future<void> setEnabled(String id, {required bool isEnabled}) =>
      runDb(() async {
        final count = await _db.update(
          Tables.reminders,
          {
            ReminderCols.isEnabled: isEnabled ? 1 : 0,
            Cols.updatedAt: _clock.now().millisecondsSinceEpoch,
          },
          where: '${Cols.id} = ?',
          whereArgs: [id],
        );
        if (count == 0) {
          throw RecordNotFoundException('Reminder $id not found');
        }
      });

  Future<void> deleteReminder(String id) => runDb(() async {
    final count = await _db.delete(
      Tables.reminders,
      where: '${Cols.id} = ?',
      whereArgs: [id],
    );
    if (count == 0) throw RecordNotFoundException('Reminder $id not found');
  });
}
