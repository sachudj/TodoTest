# File Reference — TodoTest

Complete description of every source file in the project.

---

## Package.swift

**Path:** `TodoTest/Package.swift`  
**Role:** Swift Package Manager manifest.

| Field | Value |
|-------|-------|
| `swift-tools-version` | 5.9 |
| Platform | macOS 14.0 |
| Target type | `.executableTarget` |
| Target name | `TodoTest` |
| Sources path | `Sources/TodoTest/` |

No external dependencies — the app relies entirely on Apple frameworks (SwiftUI, SwiftData, UserNotifications).

---

## TodoItem.swift

**Path:** `Sources/TodoTest/TodoItem.swift`  
**Role:** SwiftData persistence model.

```swift
@Model final class TodoItem
```

### Properties

| Property | Type | Description |
|----------|------|-------------|
| `id` | `UUID` | Unique identifier. Decorated with `@Attribute(.unique)` to prevent duplicate records. |
| `title` | `String` | The human-readable task description. |
| `isCompleted` | `Bool` | `false` = pending, `true` = done. Defaults to `false`. |
| `timestamp` | `Date` | Creation time, set automatically in `init`. Used for sort ordering. |

### Initialiser

```swift
init(title: String, isCompleted: Bool = false)
```

Sets `id = UUID()` and `timestamp = Date()` automatically.

---

## TodoViewModel.swift

**Path:** `Sources/TodoTest/TodoViewModel.swift`  
**Role:** MVVM ViewModel — all business logic, persistence writes, and notification management.

```swift
@MainActor final class TodoViewModel: ObservableObject
```

### Published Properties

| Property | Type | Purpose |
|----------|------|---------|
| `todos` | `[TodoItem]` | Current full list returned by the last fetch. |
| `newTodoTitle` | `String` | Bound to the add-task text field. |
| `editingTodo` | `TodoItem?` | The item currently being edited; drives the edit sheet. `nil` = sheet closed. |
| `editingTitle` | `String` | Bound to the edit sheet text field. |

### Computed Properties

| Property | Type | Returns |
|----------|------|---------|
| `pendingCount` | `Int` | Number of incomplete items in `todos`. |
| `completedCount` | `Int` | Number of completed items in `todos`. |

### Methods

#### CRUD

| Method | Description |
|--------|-------------|
| `fetchTodos()` | Runs a `FetchDescriptor<TodoItem>` sorted by `timestamp` descending and updates `todos`. |
| `addTodo()` | Validates `newTodoTitle`, creates a `TodoItem`, inserts into context, saves, refetches, schedules notifications. |
| `toggleCompletion(_ item:)` | Flips `isCompleted`, saves, refetches, reschedules notifications. |
| `startEditing(_ item:)` | Sets `editingTodo` and copies the title to `editingTitle` to open the sheet. |
| `saveEdit()` | Writes `editingTitle` back to `editingTodo.title`, saves, clears edit state, refetches. |
| `cancelEdit()` | Clears `editingTodo` and `editingTitle` without saving. |
| `deleteTodo(_ item:)` | Deletes a single item, saves, refetches, reschedules. |
| `deleteTodos(at:from:)` | Supports swipe-to-delete (`IndexSet` over a filtered array). |

#### Notifications

| Method | Description |
|--------|-------------|
| `requestNotificationPermissions()` | Calls `UNUserNotificationCenter.requestAuthorization` with `.alert .sound .badge`. Invoked once in `init`. On grant, calls `scheduleNotifications()`. |
| `scheduleNotifications()` | Removes the existing repeating request and creates a new one if pending tasks exist. Uses identifier `"com.todotest.pending-reminder"`. Interval: **4 hours** (`reminderInterval` constant). |

### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `reminderInterval` | `4 * 60 * 60` s | How often the background reminder fires. Change here to adjust globally. |
| `notificationID` | `"com.todotest.pending-reminder"` | Stable ID used to find and remove the existing request before rescheduling. |

---

## ContentView.swift

**Path:** `Sources/TodoTest/ContentView.swift`  
**Role:** All SwiftUI views.

### `TodoFilter` (enum)

```swift
enum TodoFilter: String, CaseIterable, Identifiable
```

Cases: `.all`, `.pending`, `.completed`. Drives the segmented picker and `filteredTodos` computation.

---

### `ContentView`

Thin relay view. Reads `ModelContext` from `@Environment` (available after `.modelContainer` is applied by the scene) and passes it into `TodoListView`. This pattern is required because `@Environment` cannot be read inside an `init`.

---

### `TodoListView`

The primary screen. Owns a `@StateObject TodoViewModel` initialised with the injected `ModelContext`.

#### Subviews (private computed vars)

| Var | Description |
|-----|-------------|
| `addTaskBar` | `HStack` with a `TextField` + `+` button. Submits on ⌘↩ or button tap. |
| `filterPicker` | `.segmented` `Picker` over `TodoFilter.allCases`. |
| `list` | `List` of `TodoRowView` items with `.alternatingRowBackgrounds()` and `.onDelete` for swipe-to-delete. |
| `emptyState` | Centred icon + message shown when `filteredTodos` is empty. |
| `statusBar` | Footer showing pending and completed counts. |

---

### `TodoRowView`

Renders a single `TodoItem` in the list.

| Element | Behaviour |
|---------|-----------|
| Circle button | Calls `toggleCompletion`. Uses `checkmark.circle.fill` (green) when done. |
| Title text | Struck-through and greyed when completed. |
| Timestamp | Caption below the title, formatted as abbreviated date + short time. |
| Hover buttons | Edit (pencil) and Delete (trash) appear on hover via `.onHover`. Fade in/out. |
| Context menu | Right-click shows Edit and Delete actions as an alternative. |

---

### `EditTodoSheet`

Modal sheet for editing a task title.

| Element | Behaviour |
|---------|-----------|
| `TextField` | Bound to `viewModel.editingTitle`. Submits on Return. |
| Cancel button | Calls `viewModel.cancelEdit()`, dismisses sheet. |
| Save button | Calls `viewModel.saveEdit()`. Disabled when field is blank. |

The sheet is presented/dismissed by `TodoListView` via `.sheet(item: $viewModel.editingTodo)`.

---

## TodoTestApp.swift

**Path:** `Sources/TodoTest/TodoTestApp.swift`  
**Role:** `@main` app entry point.

### `NotificationDelegate`

```swift
private final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate
```

Implements `userNotificationCenter(_:willPresent:withCompletionHandler:)` to present `.banner` and `.sound` even when the app is in the foreground (default macOS behaviour suppresses notifications for the active app).

### `TodoTestApp`

```swift
@main struct TodoTestApp: App
```

| Scene modifier | Effect |
|----------------|--------|
| `.modelContainer(for: TodoItem.self)` | Creates the SwiftData SQLite store and injects `ModelContext` into the environment for all child views. |
| `.defaultSize(width: 480, height: 620)` | Sets the initial window size. |
| `.commands { CommandGroup(replacing: .newItem) {} }` | Removes the File › New Window menu item which is irrelevant for this single-window app. |

The `NotificationDelegate` instance is held as a stored property to prevent ARC from deallocating it.
