import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stash_note/core/database/app_database.dart';
import 'package:stash_note/core/database/tables.dart';
import 'package:stash_note/core/error/result.dart';
import 'package:stash_note/core/services/logger_service.dart';
import 'package:stash_note/core/utils/clock.dart';
import 'package:stash_note/core/utils/id_generator.dart';
import 'package:stash_note/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:stash_note/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:stash_note/features/settings/domain/entities/theme_preference.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late SettingsRepositoryImpl repo;

  setUp(() async {
    database = await openTestDatabase();
    repo = SettingsRepositoryImpl(
      SettingsLocalDataSource(database),
      const LoggerService(),
    );
  });
  tearDown(() => database.close());

  Future<ThemePreference> read() async =>
      (await repo.getThemePreference() as Success<ThemePreference>).value;

  test('defaults to system when nothing is saved', () async {
    expect(await read(), ThemePreference.system);
  });

  test('saves and reads back every choice, replacing the old one', () async {
    for (final preference in [
      ThemePreference.dark,
      ThemePreference.light,
      ThemePreference.system,
    ]) {
      expect(await repo.setThemePreference(preference), isA<Success<void>>());
      expect(await read(), preference);
    }
    final rows = await database.db.query(Tables.settings);
    expect(rows, hasLength(1), reason: 'one row per key');
  });

  test('survives closing and reopening the database file', () async {
    final dir = await Directory.systemTemp.createTemp('settings_test');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/stash.db';
    Future<AppDatabase> open() => AppDatabase.open(
      factory: databaseFactoryFfi,
      path: path,
      clock: const Clock(),
      ids: const IdGenerator(),
    );

    final first = await open();
    await SettingsRepositoryImpl(
      SettingsLocalDataSource(first),
      const LoggerService(),
    ).setThemePreference(ThemePreference.dark);
    await first.close();

    final second = await open();
    addTearDown(second.close);
    final result = await SettingsRepositoryImpl(
      SettingsLocalDataSource(second),
      const LoggerService(),
    ).getThemePreference();
    expect((result as Success<ThemePreference>).value, ThemePreference.dark);
  });

  test('an unknown stored value falls back to system', () async {
    await SettingsLocalDataSource(database)
        .write(SettingsLocalDataSource.themeModeKey, 'sepia');
    expect(await read(), ThemePreference.system);
  });

  test('a database error is a failure, not a throw', () async {
    await database.close();
    expect(await repo.getThemePreference(), isA<Err<ThemePreference>>());
    expect(
      await repo.setThemePreference(ThemePreference.dark),
      isA<Err<void>>(),
    );
    database = await openTestDatabase(); // for tearDown
  });
}
