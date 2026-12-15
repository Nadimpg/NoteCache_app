# CLAUDE.md — StashNote

Guidance for anyone (human or AI) writing code in this repository. Read this before making changes. If a rule here conflicts with a request, raise the conflict instead of quietly breaking the rule.

---

## 1. Project overview

**StashNote** is an offline-first Android app that helps people remember where they keep their belongings. Users build a tree of places (Home › Bedroom › Wardrobe › Top shelf), add items with photos, categories and tags, and find them again with fast search.

| Fact | Value |
|---|---|
| Platform | Android (other platform folders exist but are not targets) |
| App ID / namespace | `com.personal.notecache` — **never change it**; it is permanent once published |
| Display name | StashNote |
| Stack | Flutter 3.50 · Dart 3.14 · GetX · Clean Architecture · sqflite (SQLite) · Material Design 3 |
| Data | 100% on the device. No backend, no network calls, no accounts |

**Out of scope, permanently:** payments, subscriptions, in-app purchases, ads, analytics/tracking SDKs, required sign-in, cloud backends. Do not add them, stub them, or "prepare" for them.

### Commands

```bash
flutter pub get
flutter analyze                 # must report 0 issues before any task is done
flutter test                    # all tests must pass
flutter test --coverage
dart format lib test
flutter run                     # debug on device/emulator
flutter build appbundle --release
```

---

## 2. Strict rules (non-negotiable)

1. **Never put business logic inside UI widgets.** Widgets render state and forward user events to a controller. Validation rules, calculations, database or file access, and decisions belong in use cases, repositories or controllers.
2. **Never use `setState` when GetX is appropriate.** Screen state lives in a controller as `Rx`/`.obs` values. `setState` is allowed only for purely visual, widget-local state that no other code reads (for example an animation toggle inside a reusable widget in `core/widgets`). Screens and feature widgets never use `setState`.
3. **Never create duplicate controllers.** One controller per screen responsibility, registered once in that route's binding. Check `Get.isRegistered` patterns and existing bindings before adding one. Never call `Get.put` inside `build()`.
4. **Never add unnecessary dependencies.** The approved package list is in §8. A new package needs a clear reason that the SDK or existing packages cannot cover, and must be mentioned to the user before it is added.
5. **Never implement fake or placeholder functionality.** No hard-coded sample data shown as real, no buttons that do nothing, no `TODO: implement` behind visible UI, no simulated delays. If a feature is not finished, it is not reachable in the UI.
6. **Every feature must work offline.** No code path may require the network. Assume airplane mode always.
7. **Never introduce payment or monetization functionality** — including "Pro" badges, locked features, donation links or ad placeholders.
8. **Always run `flutter analyze` after implementation** and fix every issue (errors, warnings and infos) before calling a task done. Also run `flutter test`.
9. **Write tests for important business logic** — every use case with rules, every repository, every migration (see §11).
10. **Preserve existing working features when modifying code.** Read the code you are changing and its callers first. Run the full test suite after changes. Do not delete or rewrite unrelated code, and do not change public behaviour that was not part of the request.

---

## 3. Clean Architecture rules

```
presentation  ──▶  domain  ◀──  data
 (widgets,          (entities,     (models, data sources,
  controllers,       use cases,     repository impls,
  bindings)          repo interfaces) sqflite, files)
```

- **Dependencies point inward only.** `domain` imports nothing from `data`, `presentation`, Flutter, GetX or sqflite — pure Dart only (plus `core/error`, `core/usecase`, `core/utils` that are themselves pure).
- `presentation` depends on `domain` (use cases and entities). It never imports `data` — except inside **bindings**, which are the only place that wires data implementations to domain interfaces.
- `data` implements `domain` repository interfaces and converts **Models ⇄ Entities**. Models own `toMap`/`fromMap`; entities have no serialization.
- **Use cases** hold business rules (validation, cycle checks, limits, multi-step operations). One public `call(...)` method each. Keep them small; a use case that only forwards to a repository is fine when it keeps the layering consistent.
- **Repositories** return `Future<Result<T>>` (or `Stream<Result<T>>`) and never throw. They catch data-layer exceptions and map them to `Failure`s.
- **Data sources** do raw SQL and file I/O and *may* throw typed exceptions (`core/error/exceptions.dart`).
- Cross-feature access goes through the other feature's **domain** layer (its use cases, entities or repository interface), never its data layer.
- **One exception for presentation:** a feature may reuse another feature's *widgets* that depend only on domain entities (e.g. `items/presentation/widgets/item_summary_tile.dart` is used by dashboard and search). Never reuse another feature's controllers or bindings.
- Shared, feature-agnostic code lives in `core/`. Feature-specific code never goes in `core/`.

---

## 4. Folder organization

```
lib/
├── main.dart                        # runZonedGuarded, init, runApp
├── app/
│   ├── stash_note_app.dart          # GetMaterialApp, themes, initialBinding
│   ├── bindings/initial_binding.dart
│   └── routes/
│       ├── app_routes.dart          # route name constants only
│       ├── app_pages.dart           # GetPage list + bindings
│       └── middlewares/
├── core/
│   ├── database/                    # app_database, tables, db_errors (runDb), migrations/
│   ├── error/                       # exceptions, failures, result, guard (exception → Failure)
│   ├── services/                    # image_storage, photo_picker, logger
│   ├── theme/
│   ├── usecase/
│   ├── state/                       # ViewState, UiMessageMixin
│   ├── utils/                       # validators, Clock, IdGenerator
│   └── widgets/                     # design-system components (see §11)
└── features/
    └── <feature>/                   # shell, dashboard, items, categories, locations,
        ├── data/                    #   search, settings, reminders, backup
        │   ├── datasources/
        │   ├── models/
        │   └── repositories/        # *_repository_impl.dart
        ├── domain/
        │   ├── entities/
        │   ├── repositories/        # abstract interfaces
        │   └── usecases/
        └── presentation/
            ├── bindings/
            ├── controllers/
            ├── pages/
            └── widgets/             # widgets used only by this feature

test/                                # mirrors lib/ exactly
├── core/
├── features/<feature>/{data,domain,presentation}/
└── helpers/                         # in-memory DB factory, fixtures, fakes
```

- A file lives in exactly one feature. If two features need it, move it to `core/` (if generic) or expose it through the owning feature's domain layer.
- One public class per file (small private helper widgets in the same file are fine).
- No barrel files that re-export whole layers; import what you use.

---

## 5. Naming conventions

| Thing | Convention | Example |
|---|---|---|
| Files & folders | `snake_case` | `item_form_controller.dart` |
| Classes, enums, typedefs | `UpperCamelCase` | `ItemFormController` |
| Variables, methods, params | `lowerCamelCase` | `selectedLocationId` |
| Constants | `lowerCamelCase` (Dart style) | `maxImagesPerItem` |
| Private members | leading `_` | `_loadItem()` |
| Booleans | `is/has/can/should` prefix | `isFavorite`, `hasImages` |
| Entity | noun | `Item`, `Location` |
| Model | `<Entity>Model` | `ItemModel` |
| Repository interface / impl | `<Name>Repository` / `<Name>RepositoryImpl` | `ItemRepository` |
| Data source | `<Name>LocalDataSource` | `ItemLocalDataSource` |
| Use case | verb + noun | `CreateItem`, `MoveLocation`, `SearchItems` |
| Controller | `<Screen>Controller` | `LocationDetailController` |
| Binding | `<Screen>Binding` | `LocationDetailBinding` |
| Page (route screen) | `<Name>Page` | `ItemDetailPage` |
| Reusable widget | descriptive noun | `LocationBreadcrumb` |
| Route constants | `AppRoutes.<name>` | `AppRoutes.itemDetail` |
| DB tables / columns | `snake_case`, plural tables | `item_images.item_id` |
| Failures / exceptions | `<Kind>Failure` / `<Kind>Exception` | `ConflictFailure` |

---

## 6. Flutter coding standards

- Follow `flutter_lints` (configured in `analysis_options.yaml`) and `dart format` (80 columns). Zero analyzer issues.
- **Material library (decided in Phase 0):** app code imports **only** `package:material_ui/material_ui.dart`. `package:flutter/material.dart` is deprecated in Flutter 3.50 — never import it.
  - GetX 4.7.3 (latest stable; v5 is still a release candidate) builds a *legacy* `MaterialApp` inside `GetMaterialApp`. `material_ui` widgets cannot see legacy theme/localizations and crash ("No MaterialLocalizations found").
  - Therefore `GetMaterialApp.builder` **must** wrap the app in the `material_ui` ancestors: `Localizations.override(delegates: GlobalMaterialLocalizations.delegates)` → `Theme(data: appTheme)` → `ScaffoldMessenger`. This was verified by a widget test (routing with params, bindings, controller disposal on pop, TextField, SnackBar, dialog, M3 theme).
  - Consequences: set themes through that builder `Theme`, not `GetMaterialApp.theme`; show SnackBars with `ScaffoldMessenger.of(context)` and dialogs with `showDialog` — never `Get.snackbar`, `Get.dialog`, `Get.bottomSheet` or `Get.defaultDialog` (they build legacy Material widgets).
  - Revisit when a stable GetX release adopts `material_ui`.
- Use `const` constructors and `const` widgets wherever possible.
- Prefer `StatelessWidget` + `GetView<Controller>` / `Obx` for screens.
- Keep `build()` methods short: extract widgets into classes (not helper methods returning widgets) once a section exceeds ~40 lines or is reused.
- Wrap only the smallest subtree that depends on reactive state in `Obx`.
- No `!` null assertions on values that can legitimately be null; handle the null case.
- Use Dart 3 features: sealed classes, pattern matching, records, `switch` expressions — especially for `Result` and `ViewState`.
- Entities are immutable (`final` fields, `copyWith`, value equality via `==`/`hashCode`).
- No `print`. Use `LoggerService` (writes a local log file; never sends anything).
- No magic numbers/strings in widgets: spacing, sizes and limits come from `core/theme` or named constants.
- All user-facing strings go through one place (`core/constants/strings` or an l10n setup if introduced), so they can be translated later.
- `async` code: always `await` or explicitly `unawaited(...)`; check `mounted`/controller lifecycle before using context after an `await`.
- Dispose everything you create: `TextEditingController`, `FocusNode`, `ScrollController`, `StreamSubscription`, `Worker` — in the controller's `onClose()`.

---

## 7. GetX state management rules

**Use GetX for three things only:** state (`Rx`, `Obx`), dependency injection (bindings), and routing (`GetPage`, `Get.toNamed`). Don't use GetX's `GetConnect`, `GetStorage` or `Get.snackbar`-everywhere patterns.

### Controllers
- One controller per screen (or per independent screen section such as a reusable picker). Controllers call **use cases**, never data sources or the database.
- Expose screen state as a single `Rx<ViewState<T>>`:
  ```
  sealed ViewState<T>: Loading | Success(T data) | Empty | Error(Failure failure)
  ```
  Pages render it with a `switch`. No scattered `isLoading` / `hasError` booleans.
- Form screens may additionally hold field-level `Rx` values and `TextEditingController`s.
- Load initial data in `onInit()` (or `onReady()` if it needs the first frame). Clean up in `onClose()`.
- Read route arguments (`Get.parameters` / `Get.arguments`) only in the controller, never in widgets.
- Use `debounce`/`ever` workers for reactive side effects (e.g. search input, 300 ms); dispose them.
- Controllers never hold `BuildContext` and never import widgets beyond what's needed for controllers like `TextEditingController`.

### Bindings and dependency injection
- **`InitialBinding`** (app lifetime, `permanent: true`): `AppDatabase`, `LoggerService`, `Clock`, `IdGenerator`, **all repositories** (shared by several features; `ItemRepository` must be a single instance because screens listen to its `changes` stream), and `ThemeController`. `main.dart` runs it before `runApp` and awaits `ThemeController.load()` so the saved theme applies on the first frame.
- **Feature bindings** register controllers lazily and construct their (stateless) use cases inline:
  ```dart
  Get.lazyPut(() => ItemSearchController(
    searchItems: SearchItems(Get.find()),        // Get.find<ItemRepository>()
    setFavorite: SetItemFavorite(Get.find()),
    watchChanges: WatchItemChanges(Get.find()),
  ));
  ```
- Register repositories by their **interface type** so tests and other features depend on the abstraction.
- Every `GetPage` that has a controller has a binding. Never `Get.put` inside widgets.
- Shell tab controllers (dashboard, the two `ItemListController`s tagged `all` / `favorites`) are registered once by `ShellBinding` so tab state survives switching. The Settings tab uses `SettingsController` (also registered by `ShellBinding`) plus the app-wide `ThemeController` for the theme.
- **Live data:** list/dashboard controllers subscribe to `WatchItemChanges` and reload *silently* (keeping current content) after any item write. No global event bus.
- **SnackBars from controllers:** mix in `UiMessageMixin` and call `showMessage(...)`; the page wraps its `Scaffold` in `UiMessageListener(messages: controller.messages)`. The root `ScaffoldMessenger` keeps a message visible across a route pop (e.g. "Item saved").
- **Stale loads:** controllers tag each load with an incrementing id and drop results from superseded loads.
- Before adding a registration, search for an existing one — duplicate registrations are a bug (rule 3).

### Routing
- All route names are constants in `AppRoutes`; all pages are declared in `AppPages`.
- Pass **IDs, not objects** between screens (`/items/:id`). The destination reloads from the database.
- A form returns its outcome with `Get.back(result: true)`; the caller refreshes on `true`. No global event bus.
- Route guards (e.g. onboarding) are `GetMiddleware`s in `app/routes/middlewares/`.

---

## 8. Approved dependencies

| Package | Purpose |
|---|---|
| `get` | State, DI, routing |
| `sqflite` | SQLite database |
| `path`, `path_provider` | Paths; app documents directory |
| `image_picker` | Camera / system photo picker; also resizes and compresses at pick time (`maxWidth`/`maxHeight`/`imageQuality`) |
| `flutter_local_notifications` | Local (on-device) notifications. Needs core library desugaring and `compileSdk` 37 (set in `android/app/build.gradle.kts`) |
| `timezone` | `TZDateTime` for `zonedSchedule`. Already a dependency of `flutter_local_notifications`; listed explicitly because we import it. Only `tz.UTC` is used — no time zone database is loaded |
| `uuid` | TEXT primary keys |
| `intl` | Date / number formatting |
| `archive` | Backup ZIP (`backup.json` + photos), streamed to/from disk |
| `file_picker` | System file dialogs (Storage Access Framework): `saveFileFromStream` writes the backup where the user chooses, `pickFile` opens one to restore. Declares no permissions, only `<queries>` for the document intents |
| dev: `flutter_lints`, `mocktail`, `sqflite_common_ffi` | Linting, mocks, in-memory SQLite in tests |

Also `material_ui` (the Material library itself) and `cupertino_icons` (template default).

Deliberately **not** used: `flutter_image_compress` (its Android plugin applies the Kotlin Gradle Plugin, which future Flutter versions will refuse to build; `image_picker` covers resizing), `google_fonts` (downloads fonts over the network — the app uses the platform font; bundle a font as an asset if one is ever needed), `json_serializable`/`build_runner` (models use hand-written `toMap`/`fromMap`; `dart:convert` covers backup JSON), `dartz`/`fpdart` (use our sealed `Result`), `shared_preferences`/`get_storage` (use the `settings` table), `permission_handler` (not needed), `share_plus` (was approved for backup export, but `file_picker`'s save dialog covers it), any analytics, crash-reporting, ads, auth or networking SDK. Adding anything else requires a stated reason (rule 4).

---

## 9. Database rules

### Connection
- One `AppDatabase` instance for the whole app (registered in `InitialBinding`). Nothing else opens the database.
- On open: `PRAGMA foreign_keys = ON;` and WAL journal mode.
- Table and column names are constants in `core/database/tables.dart`. No raw table-name strings elsewhere.

### Schema (current: v3)
| Table | Purpose / key constraints |
|---|---|
| `locations` | Tree of places. `parent_id` → `locations.id` **ON DELETE RESTRICT**. Sibling names unique via expression index `(IFNULL(parent_id, ''), name COLLATE NOCASE)` (plain UNIQUE would not cover root rows, where `parent_id` is NULL). Max depth 6 (enforced in use case). |
| `categories` | `UNIQUE(name COLLATE NOCASE)`. Seeded defaults have `is_default = 1`. |
| `items` | `location_id` → locations **RESTRICT**; `category_id` → categories **SET NULL**; `CHECK(quantity >= 0)`; `is_favorite`, `is_archived` flags. v2 adds `purchase_date`, `warranty_expires_on`, `expires_on` (TEXT `YYYY-MM-DD`, indexed for future reminders). |
| `item_images` | `item_id` → items **CASCADE**. Stores relative `file_path`; `items.cover_image_id` points at the item's photo. The item form manages **one** photo today; the table allows more later (max 5, use case). |
| *(compat)* | Write SQL that runs on **old Android SQLite** (API 24 ≈ SQLite 3.9): no `HAVING` without `GROUP BY`, no expressions in `ORDER BY` of a compound `SELECT` (wrap it in a subquery), no `UPSERT … ON CONFLICT DO UPDATE`, no window functions. |
| `tags`, `item_tags` | Many-to-many; both FKs **CASCADE**; `UNIQUE(name COLLATE NOCASE)` on tags. |
| `item_events` | History (`created`, `moved`, `edited`); `item_id` → items **CASCADE**. |
| `settings` | Key/value app settings (theme, onboarding done, last backup). |
| `reminders` (v3) | `kind` = `warranty` / `expiry` (follow the item's date, `lead_days` before it, via a join — editing the item moves the reminder) or `custom` (own `title` + `remind_on`). `minute_of_day` is local wall time. `notification_id` INTEGER UNIQUE is the stable system notification id (allocated `MAX+1` inside the insert transaction, never reused). `item_id` → items **CASCADE**. Partial unique index `(item_id, kind) WHERE kind != 'custom'`: one warranty and one expiry reminder per item. |
| *(search)* | **No FTS5** — many Android system SQLite builds lack the FTS5 module. Search uses `LIKE … ESCAPE '\'` on name, notes, room and storage-spot names (fast enough for thousands of local items). Revisit only with a bundled SQLite (`sqlite3_flutter_libs`), which needs approval (rule 4). |

### Conventions
- Primary keys: `TEXT` UUID v4 generated in Dart.
- Timestamps: `INTEGER` Unix epoch milliseconds (UTC). `created_at` and `updated_at` on every mutable table; data sources set `updated_at` on every update.
- **Calendar dates** (purchase, warranty, expiry) are `TEXT 'YYYY-MM-DD'` via `core/utils/calendar_date.dart` — never epoch, so they don't shift with time zones.
- **Rooms and storage spots** are rows in `locations`: a room is a root location, a storage spot is its child. `items.location_id` points at the most specific one. The item data source finds-or-creates them by name (case-insensitive) *inside the item's transaction*; rooms are kept when their items are deleted (they feed form suggestions). A location change logs a `moved` event, other edits `edited`.
- Booleans: `INTEGER` 0/1, converted in models.
- File paths: **relative** to the app documents directory. Never store absolute paths.
- Names are trimmed before saving; uniqueness is case-insensitive.

### Queries
- **Always use parameter binding** (`?` / `whereArgs`). Never build SQL by concatenating user input. Escape `%`, `_` and `\` in user text used with `LIKE`.
- Any operation touching more than one row or table runs in a **transaction** (`db.transaction`), e.g. moving an item + writing its `item_events` row, deleting a location + reassigning its items.
- Location breadcrumbs and subtree queries use a recursive CTE (`WITH RECURSIVE`).
- Paginate or limit list queries that can grow unbounded (search results, history).
- Add an index for any column used in frequent `WHERE`/`ORDER BY`/`JOIN`.

### Migrations
- The schema version lives in `AppDatabase`. Each version has a file in `core/database/migrations/` (`migration_v2.dart`, …), applied in order inside `onUpgrade`, in a transaction.
- **Never edit a migration that has shipped.** Add a new one.
- Every new migration needs a test that upgrades from the previous version with sample data and asserts that data survives and the schema matches a fresh install.
- Deleting data in a migration requires explicit user approval.

---

## 10. Error handling standards

**Flow:** data source throws typed exception → repository catches and returns `Failure` → use case may return `ValidationFailure` early → controller maps `Failure` to `ViewState.error` or a SnackBar → UI shows a human message.

- `core/error/exceptions.dart`: sealed `AppException` → `LocalDatabaseException`, `DuplicateEntryException`, `ReferenceException`, `RecordNotFoundException`. Data sources wrap every query in `runDb(...)` (`core/database/db_errors.dart`), which converts sqflite errors into these.
- Repositories wrap every call in `guard(...)` (`core/error/guard.dart`), which converts exceptions into `Failure`s and logs unexpected ones.
- `core/error/failures.dart`: `sealed class Failure` with `DatabaseFailure`, `StorageFailure`, `ValidationFailure(field, message)`, `NotFoundFailure`, `ConflictFailure`, `UnexpectedFailure`.
- `core/error/result.dart`: `sealed class Result<T>` → `Success<T>(value)` | `Err<T>(failure)`.
- **Repositories never throw.** Controllers never wrap use cases in try/catch for expected errors; they `switch` on the `Result`.
- Never swallow errors silently. Every `catch` either returns a `Failure` or logs and rethrows.
- User-facing messages are friendly and actionable ("A place with this name already exists here"), never raw exception text or stack traces.
- Recoverable screen errors show `ErrorStateWidget` with a **Retry** action; action errors (save, delete) show a SnackBar and keep the user's input.
- Destructive actions (delete item/location, restore backup, clear data) always require confirmation via `showConfirmDialog(...)`. Forms with unsaved changes ask before discarding (`PopScope`).
- Global handlers in `main.dart`: `FlutterError.onError`, `PlatformDispatcher.instance.onError`, `runZonedGuarded` → `LoggerService` (currently the platform log via `dart:developer`; no log file yet; nothing is ever uploaded). If the database cannot open, `main.dart` shows a dedicated startup error screen.

### Validation
- Business rules live in use cases (or pure validators in `core/utils/validators.dart` they call):
  - names: trimmed, 1–80 characters; descriptions ≤ 1000
  - item: name, **category** and **room** required; storage spot optional (≤ 80); purchase date not in the future; warranty expiry not before purchase; expiry date may be in the past (`validateItemInput` in `items/domain/usecases/item_input_rules.dart` returns every error at once for the form)
  - quantity: integer ≥ 0
  - location depth ≤ 6; a location can't be moved into itself or its own subtree
  - ≤ 5 images per item
- Form fields reuse the same validators for instant feedback — the rules are defined once.
- Database constraints (NOT NULL, CHECK, UNIQUE, FK) are the final safety net, not the primary validation.

### Image storage
- Pick through the `PhotoPicker` interface (`core/services/photo_picker.dart`; `ImagePickerPhotoPicker` uses `image_picker` with `maxWidth: 1600, maxHeight: 1600, imageQuality: 80`) and recover a pick lost to process death with `recoverLostPhoto()`. `ImageStorageService` copies it to `<appDocuments>/images/items/<uuid>.<ext>`. No separate thumbnail files.
- Domain code expresses photo edits as `PhotoChange` (`KeepPhoto` / `RemovePhoto` / `ReplacePhoto(sourcePath)`) on `ItemInput`; entities expose the **absolute** path, the database stores the relative one.
- **Write order** (in `ItemRepositoryImpl`): copy the new file first, then the DB transaction; if the DB write fails, delete the new file. Replaced/removed/deleted files are deleted only after commit.
- An orphan-file sweep (`CleanUpOrphanPhotos`) runs at startup, unawaited, and skips files younger than 10 minutes.
- Lists and grids decode images at display size with `ResizeImage`/`cacheWidth` (keeps memory low); full-size decoding only on detail/gallery screens.

---

## 11. UI/UX guidelines

- **Material Design 3** throughout, using the design system in `core/theme` (`AppColors` hand-tuned schemes, `AppTextStyles`, `AppSpacing`/`AppRadius`/`AppMotion`/`AppBreakpoints`, `AppTheme`). No dynamic color — the curated palette is part of the product's look. Theme mode (System/Light/Dark) is stored in `settings`.
- **Use the design-system components** in `core/widgets` before building new ones: `CustomButton`, `CustomTextField`, `CustomAppBar`, `EmptyStateWidget`, `LoadingWidget`, `ErrorStateWidget` (not `ErrorWidget`, which Flutter already defines), `SectionHeader`, `SearchEntryBar`, `StatCard`, `InventoryTile`, `IconBadge`, `ResponsiveContent`, `DateField`, `AutocompleteTextField`, `showOptionSheet`, `showConfirmDialog`, `UiMessageListener`.
- **Responsive shell:** `NavigationBar` on compact widths, `NavigationRail` from 600 dp; content capped with `ResponsiveContent`; dashboard switches to two columns on wide content areas.
- Tabs: **Home · All items · Favorites · Settings**. Quick Add (FAB) on Home (unless the empty state already offers it) and All items. Back from another tab returns to Home first.
- Use theme tokens (`Theme.of(context).colorScheme`, `textTheme`) — no hard-coded colors or font sizes in widgets.
- Spacing on a 4 dp grid using shared constants.
- **Every list screen has four states**: loading (skeleton or progress indicator), empty (`EmptyStateWidget` with a clear call-to-action, e.g. "Add your first place"), error (`ErrorStateWidget` + Retry), and content.
- Primary action per screen as a FAB or filled button; destructive actions in red (`colorScheme.error`) with confirmation.
- Show the location breadcrumb wherever an item appears — answering "where is it?" is the core purpose of the app.
- Search is reachable in one tap from anywhere in the shell and returns results as the user types.
- **Reminders** (`features/reminders`): list at Settings › Reminders (Upcoming / Needs a date / Past — grouped by date only, so flipping a row's switch never moves it; off rows say "Off"; a permission banner with "Allow"); form at `AppRoutes.reminderForm` (`reminderIdParam` = edit, `reminderItemParam` = new for an item, opened from the item form's "Add reminder" in edit mode; neither = custom).
  - **The database is the source of truth; notifications are derived.** `SyncReminders` diffs the saved reminders against `pendingNotificationRequests()` and schedules/cancels by `notification_id` (scheduling an existing id replaces it → no duplicates; unchanged ones are left alone). Use cases never schedule directly.
  - `ReminderSyncService` (permanent `GetxService`) runs a sync at startup, after every reminder **or item** change, and on app resume; requests during a sync coalesce into one follow-up. Fire instants are computed at sync time from local wall time, so a resume after a time zone or clock change reschedules to the right moment. The payload (`NotificationPayload`: reminder id, item id, fire instant) lets a sync tell whether a pending notification is current.
  - Inexact `AndroidScheduleMode.inexactAllowWhileIdle` alarms (Android may deliver them up to about an hour late for far-off dates; a few minutes for near ones) — no exact-alarm permission. A tap opens the item (or the custom reminder).
  - `POST_NOTIFICATIONS` is requested when a reminder is saved or switched **on**; if denied the reminder is still saved and the user is told. Validation (`reminder_rules.dart`): custom needs title + date; derived kinds need the item date; an enabled reminder must be in the future.
- **Settings tab** (`features/settings`): Appearance (Light / Dark / System `SegmentedButton`; saved to the `settings` table under `theme_mode` by `ThemeController`, loaded before the first frame), Notifications (permission status with "Allow", Reminders, "Android notification settings"), Your data (Backup & restore), About (About StashNote, Privacy policy, Open-source licenses, App version). Routes `AppRoutes.about` and `AppRoutes.privacyPolicy`.
  - `SettingsController` asks for notifications through the reminders feature's domain use cases and re-reads the permission on app resume (granting in Android settings doesn't restart the app; revoking does).
  - **App version and the notification settings page come from `MainActivity.kt`** over the method channel `com.personal.notecache/app` (`getAppInfo`, `openNotificationSettings`), wrapped by `AppPlatformGateway` / `MethodChannelAppPlatformGateway`. No `package_info_plus` / `app_settings` packages: two small native calls don't justify dependencies. The version is the installed `versionName (versionCode)`, so it always matches the build.
  - **Privacy policy** is bundled text (`presentation/content/privacy_policy.dart`), readable offline. It must stay true: any change to what is stored or where data goes updates the policy and its date in the same change.
  - **Licenses** use Flutter's `showLicensePage` (licenses of every bundled package, collected at build time).
- **Backup & restore** (`features/backup`, Settings › Your data › Backup & restore). Local files only, through the system file dialogs; nothing is uploaded.
  - **Format v1** — a ZIP holding `backup.json` and `images/<file>`. JSON: `format: "stashnote.backup"`, `version: 1`, `createdAt` (ISO UTC), `schemaVersion`, then `categories`, `locations`, `items`, `reminders`. Timestamps are epoch-ms, calendar dates `YYYY-MM-DD`; `items[].photo` is an archive path (`images/…`, safe name, image extension) or absent. Constants live in `data/codec/backup_format.dart`. **A change to the JSON shape needs a new `version`** and a decoder that still reads every older one; a file with a newer version is refused ("made by a newer version of StashNote").
  - **Not included:** item history (`item_events`), tags and app settings (theme etc.).
  - **Export** (`ExportBackup`): read everything in one transaction → write the ZIP to the temp dir in an isolate (photos stored uncompressed) → save via the system dialog → always delete the temp file. A photo whose file is missing is left out and counted (`missingPhotoCount`); the item is still exported.
  - **Validation** (`BackupCodec.decode`) is all-or-nothing, before anything is written: types, required fields, the same name/quantity/description rules as the forms, real calendar dates, unique ids, every reference resolvable (category, place, parent place, reminder item), no place cycles, depth ≤ 6, reminder rules (one warranty/expiry per item; custom needs title + date). Size limits: JSON ≤ 64 MB, photo ≤ 40 MB, ≤ 200 000 records. Messages are friendly (`This backup is damaged: Item 3 has an invalid “quantity”.`) and failures always say nothing was changed.
  - **Photos on restore** are extracted only if referenced and within limits, and only if the bytes are really JPEG/PNG/WebP/HEIF; otherwise the item is restored without a photo and counted as missing.
  - **Duplicates:** `inspectBackup` counts items and reminders whose ids already exist. The page then asks: no duplicates → Cancel / Restore; duplicates → Cancel / Keep this device’s / Replace, and **Replace needs a second destructive confirmation** (`DuplicatePolicy.keepExisting` / `replaceExisting`).
  - **Restore order** (`BackupRepositoryImpl.restoreBackup`): extract to a staging dir in an isolate → copy photos into app storage → **one DB transaction** → on failure delete the copied photos (the DB rolls back) → after commit delete photos of replaced items → always delete staging and file_picker's cache copy. Categories match by id, then by name (case-insensitive); places by id, then by (parent, name) — so restoring onto another phone merges into existing rooms instead of duplicating them. Reminders get **fresh notification ids** (never reuse another device's ids); a reminder of a skipped item is skipped. After success both `ItemRepository` and `ReminderRepository` call `notifyExternalChange()`, so open screens reload and reminders resync.
  - Restored reminders schedule only once notification permission is granted on that device (the Reminders screen shows the "Allow" banner).
- **Search & filter screen** (`features/search`): text plus Favorites / Category / Room / Sort chips. All state is one immutable `SearchCriteria` (value equality) in `ItemSearchController`; text is debounced 300 ms, chip changes apply at once, and criteria equal to the last search are skipped (don't rely on `Rx` for this — GetX fires on the first equal assignment). Empty criteria (no text, no filter) never query. Results stay on screen while a new search loads; stale searches are dropped by id. Filters run in SQL (`ItemQuery.category` is a sealed `CategoryFilter`: `AnyCategory` / `InCategory(id)` / `NoCategory`; `ItemQuery.roomId` matches the room and its storage spots).
- Open the search pre-filtered with route parameters (`AppRoutes.categoryParam` = id or `noCategoryValue`, `AppRoutes.favoritesParam` = `1`): dashboard category cards and the Favorites tab's search action do this. "Clear" is pinned outside the scrolling chip row so chips never shift.
- Single-choice pickers use `showOptionSheet` (`core/widgets/option_sheet.dart`); it returns the chosen `SheetOption` so a `null` value ("Any room") is distinct from dismissing.
- Forms: validate on submit and then live; keep input on error; disable Save while saving; confirm before discarding unsaved changes. Mark required fields with `*` and a "* Required" note.
- Before opening a picker, dialog or sheet from a form, drop focus (`FocusManager.instance.primaryFocus?.unfocus()`); otherwise the last text field regains focus on close and the keyboard jumps back (`DateField` and `ItemPhotoField` do this).
- Undo (SnackBar action) for quick reversible actions like archiving or unfavoriting, where feasible.
- **Accessibility:** touch targets ≥ 48 dp; `Semantics`/`tooltip` on icon-only buttons; meaningful image descriptions; text contrast ≥ 4.5:1; layouts survive 200% font scale; nothing conveyed by color alone; test with TalkBack.
- Performance: `ListView.builder`/`SliverList` for long lists; images decoded at display size in lists; no heavy work on the UI thread (image resizing happens natively in `image_picker`). Target smooth scrolling with 5,000+ items.
- Support portrait and landscape without overflow; respect system insets (edge-to-edge).

---

## 12. Testing requirements

- `test/` mirrors `lib/`. Run `flutter test` before every hand-off; all tests must pass.
- **Required:**
  - **Use cases with rules** — unit tests covering success and every failure branch (validation, cycle detection, limits, not found).
  - **Repositories / data sources** — against a real in-memory SQLite via `sqflite_common_ffi` (`databaseFactoryFfi`, `inMemoryDatabasePath`), not mocks. Cover constraints, transactions, cascades/restricts and FTS search.
  - **Migrations** — upgrade from each previous version with data (see §9).
  - **Controllers** — state transitions (`Loading → Success/Empty/Error`) with mocked use cases (`mocktail`).
  - **Image storage & backup** — round-trip tests using a temp directory (export → import restores DB + files; failed DB write cleans up files).
- **Widget tests** for key screens: rendering each `ViewState`, form validation messages, critical flows (create item in a location, search finds it).
- Coverage target: ≥ 80% for `domain/` and `data/` layers.
- Tests must be deterministic: inject clocks and ID generators instead of calling `DateTime.now()`/`Uuid()` directly in logic under test.
- Bug fixes come with a test that fails before the fix.
- Shared fixtures live in `test/helpers/`: `openTestDatabase()` (real schema, in-memory, with `FakeClock`/`SequentialIds`), `test_images.dart` (`TestImages`: `ImageStorageService` on a temp directory, fake picked photos, `storedPhotos()`), `mocks.dart` (repositories + `MockPhotoPicker`, `MockBackupRepository`, `MockBackupFileGateway`, `MockAppPlatformGateway`), `reminder_fakes.dart` (`FakeNotificationScheduler` — replace-by-id like the device, records schedule/cancel calls, scriptable permission — plus `testReminder()`), `test_app.dart` (themed wrapper + `loadAppFonts()`), `shell_fixture.dart` (shell controllers on mocked repositories + test-only sample data).
- Migration tests open a temp **file** database at an older `version:` (a `@visibleForTesting` parameter of `AppDatabase.open`), insert data, reopen at the current version and compare columns/indexes with a fresh install (`test/core/database/migration_v2_test.dart`).
- `UiMessageMixin` messages arrive on a broadcast stream one event-loop turn later: await `Future.delayed(Duration.zero)` before asserting on them.
- `sqflite_common_ffi` runs queries on another isolate: in plain `test`s wait for conditions by polling (see `until()` in the dashboard controller test), not with `pumpEventQueue()`. In `testWidgets`, use mocked repositories (or `tester.runAsync`).
- **Golden screenshots** (`test/goldens/`, tagged `golden`) cover the design system and dashboard in light/dark/tablet. Regenerate after intentional visual changes with `flutter test --update-goldens --tags golden` and review the PNGs. Generated on macOS; use `--exclude-tags golden` elsewhere. Note: tests render shadows as solid outlines (`debugDisableShadows`).

---

## 13. Google Play compliance considerations

- **App ID** `com.personal.notecache` is final. Use Play App Signing; keep the upload keystore and `key.properties` **out of git** (add to `.gitignore`).
- **Target SDK:** keep `targetSdk` at the level Google Play currently requires for new apps and updates; check before each release. Ship as an Android App Bundle (`.aab`), with R8 shrinking enabled for release.
- **Permissions — request the minimum:**
  - `CAMERA` only if taking photos in-app requires it (prefer the system camera intent through `image_picker`); request at the moment of use with a clear reason.
  - Use the **Android Photo Picker** (via `image_picker`); do **not** request `READ_MEDIA_IMAGES` / `READ_EXTERNAL_STORAGE` — Play restricts broad media permissions.
  - No `INTERNET` permission in release unless a real, approved need appears (the app has no network features). Flutter adds `INTERNET` to debug/profile builds only, for tooling.
  - `POST_NOTIFICATIONS` and `VIBRATE` come from `flutter_local_notifications`' own manifest. Request `POST_NOTIFICATIONS` at runtime (Android 13+) only when the user turns on a feature that notifies (saving/enabling a reminder). Do not add `SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM` (restricted by Play) — reminders use inexact alarms.
  - `RECEIVE_BOOT_COMPLETED` (approved with reminders, v3) plus the plugin's two non-exported receivers (`ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver`) are declared in `AndroidManifest.xml`, so scheduled reminders survive reboots and app updates. The status icon `res/drawable/ic_stat_reminder.xml` is protected from resource shrinking by `res/raw/keep.xml`.
  - Current release manifest: `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `POST_NOTIFICATIONS`, and androidx's app-private `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` — nothing else (re-checked after adding `file_picker`, which only adds `<queries>`).
  - Review the merged manifest (`build/app/intermediates/merged_manifests/…`) before release for permissions pulled in by plugins.
- **Data safety form:** the app collects and shares **no** data; photos and records stay on the device. Keep it true — any change that sends data off-device breaks this declaration and the app's core promise.
- **Privacy policy:** provide a privacy policy URL in the Play listing (required when using the camera/photos) stating that all data stays on the device and nothing is collected or shared.
- **User control of data:** Settings must offer export, restore and "delete all data" (database + image files). Export and restore exist; "delete all data" is **not built yet** (today: uninstall or Android › Clear storage, as the privacy policy says).
- **Android Auto Backup is off** (`android:allowBackup="false"`, decided with the Settings module): Android must not copy the app's data to the user's Google account, because the privacy policy promises data leaves the device only as a backup file the user saves. Android 12+ still does direct device-to-device transfer when setting up a new phone. Our own ZIP backup is the supported method. `test/features/settings/presentation/privacy_promises_test.dart` guards this and the absence of `INTERNET`.
- **Monetization & ads declarations:** "No ads", no in-app products — consistent with rule 7.
- **Content rating questionnaire:** utility app, no user-generated content sharing, no communication features.
- **Store listing honesty:** screenshots and descriptions show only features that exist (rule 5).
- **Quality:** no crashes or ANRs on launch, works on Android's minimum supported SDK, adaptive launcher icon, correct behaviour after process death (state reloads from the database).

---

## 14. Definition of done (every task)

- [ ] Follows the layering in §3 and the rules in §2.
- [ ] Works fully offline.
- [ ] `dart format` applied; `flutter analyze` reports **0 issues**.
- [ ] Tests added/updated for business logic; `flutter test` passes.
- [ ] Existing features still work (full suite green, related screens checked).
- [ ] No new dependencies unless approved; no placeholder UI; no monetization.
- [ ] Destructive actions confirmed; errors shown as friendly messages; all four list states handled.
