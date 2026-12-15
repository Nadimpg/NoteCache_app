import '../error/failures.dart';

/// State of a screen (or section) that loads data.
///
/// Pages render it with an exhaustive `switch`; controllers expose a single
/// `Rx<ViewState<T>>` instead of separate loading/error flags.
sealed class ViewState<T> {
  const ViewState();
}

final class ViewLoading<T> extends ViewState<T> {
  const ViewLoading();
}

final class ViewSuccess<T> extends ViewState<T> {
  const ViewSuccess(this.data);

  final T data;
}

final class ViewEmpty<T> extends ViewState<T> {
  const ViewEmpty();
}

final class ViewError<T> extends ViewState<T> {
  const ViewError(this.failure);

  final Failure failure;
}
