import 'failures.dart';

/// Outcome of an operation that can fail in an expected way.
///
/// Repositories and use cases return `Result` instead of throwing; callers
/// handle both cases with a `switch`.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;

  /// The value, or `null` on failure.
  T? get valueOrNull => switch (this) {
    Success(:final value) => value,
    Err() => null,
  };

  /// The failure, or `null` on success.
  Failure? get failureOrNull => switch (this) {
    Success() => null,
    Err(:final failure) => failure,
  };
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}
