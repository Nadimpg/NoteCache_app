import 'package:mocktail/mocktail.dart';
import 'package:stash_note/core/services/photo_picker.dart';
import 'package:stash_note/features/backup/domain/repositories/backup_file_gateway.dart';
import 'package:stash_note/features/backup/domain/repositories/backup_repository.dart';
import 'package:stash_note/features/categories/domain/repositories/category_repository.dart';
import 'package:stash_note/features/items/domain/entities/item_input.dart';
import 'package:stash_note/features/items/domain/entities/item_query.dart';
import 'package:stash_note/features/items/domain/repositories/item_repository.dart';
import 'package:stash_note/features/locations/domain/repositories/location_repository.dart';
import 'package:stash_note/features/settings/domain/repositories/app_platform_gateway.dart';

class MockItemRepository extends Mock implements ItemRepository {}

class MockCategoryRepository extends Mock implements CategoryRepository {}

class MockLocationRepository extends Mock implements LocationRepository {}

class MockPhotoPicker extends Mock implements PhotoPicker {}

class MockBackupRepository extends Mock implements BackupRepository {}

class MockBackupFileGateway extends Mock implements BackupFileGateway {}

class MockAppPlatformGateway extends Mock implements AppPlatformGateway {}

/// Call once in `setUpAll` for tests that use `any()` with these types.
void registerMockFallbacks() {
  registerFallbackValue(const ItemInput(name: 'fallback'));
  registerFallbackValue(const ItemQuery());
  registerFallbackValue(PhotoSource.gallery);
}
