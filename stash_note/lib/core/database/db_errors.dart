import 'package:sqflite/sqflite.dart';

import '../error/exceptions.dart';

/// Runs a database call and rethrows sqflite errors as typed
/// [AppException]s. Data sources wrap every query with this.
Future<T> runDb<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on DatabaseException catch (e) {
    if (e.isUniqueConstraintError()) {
      throw DuplicateEntryException('Unique constraint violated', e);
    }
    final text = e.toString();
    if (text.contains('FOREIGN KEY constraint failed')) {
      throw ReferenceException('Foreign key constraint violated', e);
    }
    throw LocalDatabaseException('Database error', e);
  }
}
