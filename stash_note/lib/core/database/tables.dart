/// Table and column names. Use these constants instead of raw strings.
abstract final class Tables {
  static const locations = 'locations';
  static const categories = 'categories';
  static const items = 'items';
  static const itemImages = 'item_images';
  static const tags = 'tags';
  static const itemTags = 'item_tags';
  static const itemEvents = 'item_events';
  static const settings = 'settings';
  static const reminders = 'reminders';
}

/// Columns shared by several tables.
abstract final class Cols {
  static const id = 'id';
  static const name = 'name';
  static const description = 'description';
  static const icon = 'icon';
  static const color = 'color';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';
}

abstract final class CategoryCols {
  static const isDefault = 'is_default';
}

abstract final class ItemCols {
  static const quantity = 'quantity';
  static const locationId = 'location_id';
  static const categoryId = 'category_id';
  static const coverImageId = 'cover_image_id';
  static const isFavorite = 'is_favorite';
  static const isArchived = 'is_archived';
  static const lastSeenAt = 'last_seen_at';
  static const purchaseDate = 'purchase_date';
  static const warrantyExpiresOn = 'warranty_expires_on';
  static const expiresOn = 'expires_on';
}

abstract final class LocationCols {
  static const parentId = 'parent_id';
}

abstract final class ItemImageCols {
  static const itemId = 'item_id';
  static const filePath = 'file_path';
  static const sortOrder = 'sort_order';
}

abstract final class ItemEventCols {
  static const itemId = 'item_id';
  static const type = 'type';
  static const fromLocationId = 'from_location_id';
  static const toLocationId = 'to_location_id';
  static const note = 'note';
}

abstract final class ReminderCols {
  static const notificationId = 'notification_id';
  static const kind = 'kind';
  static const itemId = 'item_id';
  static const title = 'title';
  static const remindOn = 'remind_on';
  static const leadDays = 'lead_days';
  static const minuteOfDay = 'minute_of_day';
  static const isEnabled = 'is_enabled';
}

abstract final class SettingsCols {
  static const key = 'key';
  static const value = 'value';
}
