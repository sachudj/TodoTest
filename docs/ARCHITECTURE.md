# Architecture — TodoTest

## Pattern: MVVM (Model – View – ViewModel)

```
┌─────────────────────────────────────────────────────────┐
│                       App Layer                         │
│  TodoTestApp  (@main)                                   │
│   • creates ModelContainer for SwiftData                │
│   • installs UNUserNotificationCenter delegate          │
│   • defines WindowGroup scene                           │
└───────────────────────┬─────────────────────────────────┘
                        │ injects ModelContainer
                        ▼
┌─────────────────────────────────────────────────────────┐
│                       View Layer                        │
│                                                         │
│  ContentView                                            │
│   • reads ModelContext from @Environment                │
│   • passes ModelContext into TodoListView               │
│                                                         │
│  TodoListView                                           │
│   • owns @StateObject TodoViewModel                     │
│   • add-task bar, filter picker, List, status bar       │
│   • presents EditTodoSheet as a .sheet                  │
│                                                         │
│  TodoRowView  (per TodoItem)                            │
│   • hover-state action buttons (edit / delete)          │
│   • right-click context menu                            │
│   • calls ViewModel methods directly                    │
│                                                         │
│  EditTodoSheet                                          │
│   • modal sheet driven by ViewModel.editingTodo         │
│   • binds to ViewModel.editingTitle                     │
└───────────────────────┬─────────────────────────────────┘
                        │ @ObservedObject / @StateObject
                        ▼
┌─────────────────────────────────────────────────────────┐
│                   ViewModel Layer                       │
│  TodoViewModel  (@MainActor ObservableObject)           │
│                                                         │
│  Responsibilities:                                      │
│   • CRUD: addTodo, toggleCompletion, startEditing,      │
│           saveEdit, cancelEdit, deleteTodo              │
│   • fetchTodos() – FetchDescriptor sorted by timestamp  │
│   • save() – commits ModelContext                       │
│   • Notification scheduling (see below)                 │
│                                                         │
│  Published state:                                       │
│   @Published todos: [TodoItem]                          │
│   @Published newTodoTitle: String                       │
│   @Published editingTodo: TodoItem?                     │
│   @Published editingTitle: String                       │
└──────────┬────────────────────────┬─────────────────────┘
           │                        │
           ▼                        ▼
┌──────────────────┐   ┌────────────────────────────────┐
│   Model Layer    │   │      System Services           │
│                  │   │                                │
│  TodoItem        │   │  UNUserNotificationCenter      │
│  (@Model)        │   │   • requests .alert .sound     │
│   id: UUID       │   │     .badge authorization       │
│   title: String  │   │   • schedules repeating        │
│   isCompleted    │   │     UNTimeIntervalNotification │
│   timestamp      │   │     Trigger (4 hours)          │
│                  │   │   • cancels on task completion │
│  Persisted via   │   │                                │
│  SwiftData /     │   └────────────────────────────────┘
│  SQLite          │
└──────────────────┘
```

---

## Data Flow

```
User Action (e.g. tap "Add")
        │
        ▼
  View calls viewModel.addTodo()
        │
        ├─► modelContext.insert(item)   ← writes to SwiftData/SQLite
        ├─► modelContext.save()
        ├─► fetchTodos()                ← re-queries and updates @Published todos
        └─► scheduleNotifications()     ← updates UNUserNotificationCenter
                │
                ▼
  @Published todos changes
        │
        ▼
  SwiftUI automatically re-renders TodoListView
```

---

## Notification Scheduling Logic

```
scheduleNotifications()
  │
  ├─ filter todos where isCompleted == false  →  pending[]
  │
  ├─ remove existing request with id "com.todotest.pending-reminder"
  │
  └─ if pending.isEmpty → return (no reminder needed)
     else
       ├─ build UNMutableNotificationContent
       │    title: "Todo Reminder"
       │    body:  "1 task: <title>"  OR  "N pending tasks…"
       │
       ├─ UNTimeIntervalNotificationTrigger(timeInterval: 4h, repeats: true)
       │
       └─ UNNotificationRequest(id: "…pending-reminder", …)
            └─ notificationCenter.add(request)
```

---

## Concurrency Model

- `TodoViewModel` is annotated `@MainActor`, so all its methods run on the main thread.
- The `UNUserNotificationCenter.requestAuthorization` callback (which arrives on a background thread) dispatches back with `Task { @MainActor in … }` before touching any published state.

---

## Persistence Details

| Aspect | Detail |
|--------|--------|
| Framework | SwiftData (iOS 17 / macOS 14+) |
| Underlying store | SQLite (managed automatically) |
| Container init | `.modelContainer(for: TodoItem.self)` in the App scene |
| Context access | `@Environment(\.modelContext)` in ContentView |
| Unique constraint | `@Attribute(.unique)` on `id: UUID` |
| Sort order | Newest task first (`timestamp` descending) |
