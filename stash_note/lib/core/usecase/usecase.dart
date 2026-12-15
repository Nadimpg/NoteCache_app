import '../error/result.dart';

/// Base contract for use cases: one public operation, returning a `Result`.
abstract interface class UseCase<T, Params> {
  Future<Result<T>> call(Params params);
}

/// Parameter type for use cases that take no input.
final class NoParams {
  const NoParams();
}
