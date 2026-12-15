import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/calendar_date.dart';
import '../../../../core/utils/clock.dart';
import '../entities/item.dart';
import '../entities/item_input.dart';
import '../repositories/item_repository.dart';
import 'item_input_rules.dart';

/// Validates, normalizes and saves a new item.
class CreateItem implements UseCase<Item, ItemInput> {
  const CreateItem(this._repository, this._clock);

  final ItemRepository _repository;
  final Clock _clock;

  @override
  Future<Result<Item>> call(ItemInput input) async {
    final normalized = input.normalized();
    final failure = firstItemInputFailure(
      normalized,
      CalendarDate.dateOnly(_clock.now()),
    );
    if (failure != null) return Err(failure);
    return _repository.createItem(normalized);
  }
}
