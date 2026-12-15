import '../repositories/item_repository.dart';

/// Stream that fires whenever items change, for screens that must stay
/// current (dashboard, lists).
class WatchItemChanges {
  const WatchItemChanges(this._repository);

  final ItemRepository _repository;

  Stream<void> call() => _repository.changes;
}
