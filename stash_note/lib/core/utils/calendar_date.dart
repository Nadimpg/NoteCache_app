/// Helpers for calendar dates (no time of day), stored as `YYYY-MM-DD`.
abstract final class CalendarDate {
  /// [value] with the time of day removed (local calendar date).
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// [date] moved by [days] calendar days (DST-safe: never adds hours).
  static DateTime addDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  static String? toDb(DateTime? value) {
    if (value == null) return null;
    final y = value.year.toString().padLeft(4, '0');
    final m = value.month.toString().padLeft(2, '0');
    final d = value.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? fromDb(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final parts = value.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }
}
