/// Route names. The only place route strings are written.
abstract final class AppRoutes {
  static const shell = '/';
  static const itemForm = '/items/form';
  static const search = '/search';
  static const reminders = '/reminders';
  static const reminderForm = '/reminders/form';
  static const backup = '/backup';
  static const about = '/about';
  static const privacyPolicy = '/privacy';

  /// Query parameter carrying the item id for [itemForm] (edit mode).
  static const itemIdParam = 'id';

  /// Query parameter presetting the [search] category filter: a category
  /// id, or [noCategoryValue] for items without a category.
  static const categoryParam = 'category';
  static const noCategoryValue = 'none';

  /// Query parameter presetting the [search] favorites filter (`1`).
  static const favoritesParam = 'favorites';

  /// Query parameter carrying the reminder id for [reminderForm] (edit).
  static const reminderIdParam = 'id';

  /// Query parameter presetting the item of a new reminder ([reminderForm]).
  static const reminderItemParam = 'item';
}
