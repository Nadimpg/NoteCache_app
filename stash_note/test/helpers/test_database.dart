import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stash_note/core/database/app_database.dart';
import 'package:stash_note/core/utils/clock.dart';
import 'package:stash_note/core/utils/id_generator.dart';

/// Clock whose time only moves when told to.
class FakeClock extends Clock {
  FakeClock([DateTime? start]) : _now = start ?? DateTime(2026, 1, 1, 9);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance([Duration by = const Duration(minutes: 1)]) =>
      _now = _now.add(by);

  set current(DateTime value) => _now = value;
}

/// Sequential, readable IDs for tests.
class SequentialIds extends IdGenerator {
  int _next = 0;

  @override
  String newId() => 'id-${_next++}';
}

/// Opens a fresh in-memory database with the real schema.
Future<AppDatabase> openTestDatabase({
  Clock clock = const Clock(),
  IdGenerator ids = const IdGenerator(),
}) {
  sqfliteFfiInit();
  return AppDatabase.open(
    factory: databaseFactoryFfi,
    path: inMemoryDatabasePath,
    clock: clock,
    ids: ids,
  );
}
