/// Source of the current time. Inject it instead of calling
/// `DateTime.now()` so logic stays testable.
class Clock {
  const Clock();

  DateTime now() => DateTime.now();
}
