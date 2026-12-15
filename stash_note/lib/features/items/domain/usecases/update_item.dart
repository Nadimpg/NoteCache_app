import '../../../../core/error/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/calendar_date.dart';
import '../../../../core/utils/clock.dart';
import '../entities/item.dart';
import '../entities/item_input.dart';
import '../repositories/item_repository.dart';
import 'item_input_rules.dart';

class UpdateItemParams {
  const UpdateItemParams(this.id, this.input);

  final String id;
  final ItemInput input;
}

/// Validates, normalizes and saves changes to an existing item.
class UpdateItem implements UseCase<Item, UpdateItemParams> {
  const UpdateItem(this._repository, this._clock);

  final ItemRepository _repository;
  final Clock _clock;

  @override
  Future<Result<Item>> call(UpdateItemParams params) async {
    final normalized = params.input.normalized();
    final failure = firstItemInputFailure(
      normalized,
      CalendarDate.dateOnly(_clock.now()),
    );
    if (failure != null) return Err(failure);
    return _repository.updateItem(params.id, normalized);
  }
}
