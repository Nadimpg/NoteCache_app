import '../../../../core/error/result.dart';
import '../../../items/domain/entities/item.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../entities/reminder.dart';

/// The item date a warranty/expiry reminder follows.
DateTime? itemDateFor(ReminderKind kind, Item item) => switch (kind) {
  ReminderKind.warranty => item.warrantyExpiresOn,
  ReminderKind.expiry => item.expiresOn,
  ReminderKind.custom => null,
};

/// Loads the item (if any) and returns the date [kind] follows.
/// `Success(null)` when there is no item or the kind is custom.
Future<Result<DateTime?>> lookUpItemDate(
  ItemRepository items,
  ReminderKind kind,
  String? itemId,
) async {
  if (itemId == null || !kind.followsItemDate) return const Success(null);
  return switch (await items.getItem(itemId)) {
    Success(value: final item) => Success(itemDateFor(kind, item)),
    Err(:final failure) => Err(failure),
  };
}
