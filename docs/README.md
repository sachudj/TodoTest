# TodoTest — macOS Todo Application

A minimal, fully-featured macOS To-Do application built with **SwiftUI**, **SwiftData**, and **UserNotifications**. Follows the **MVVM** architecture pattern.

---

## Requirements

| Tool    | Minimum Version |
|---------|-----------------|
| macOS   | 14.0 (Sonoma)   |
| Xcode   | 15.0            |
| Swift   | 5.9             |

---

## How to Run

### Option 1 — Terminal (Swift Package Manager)

```bash
cd /path/to/TodoTest
swift run
```

The app window opens automatically. Use `Ctrl+C` in the terminal to quit.

### Option 2 — Xcode

```bash
open /path/to/TodoTest/Package.swift
```

Xcode opens the package. Select the **TodoTest** scheme, choose **My Mac** as the run destination, then press **⌘ R**.

### Option 3 — Build only (no launch)

```bash
swift build
# Resulting binary:
# .build/debug/TodoTest
```

---

## Features

| Feature | Detail |
|---------|--------|
| Add tasks | Text field + ⌘↩ or the + button |
| Complete tasks | Click the circle toggle on any row |
| Edit tasks | Hover a row → pencil icon, or right-click → Edit |
| Delete tasks | Hover a row → trash icon, right-click → Delete, or swipe left |
| Filter | Segmented control: All / Pending / Completed |
| Persistence | SwiftData — survives app restarts |
| Notifications | Repeating reminder every **4 hours** for pending tasks |

---

## Project Structure

```
TodoTest/
├── Package.swift                        # SPM manifest
├── docs/                                # Documentation (this folder)
│   ├── README.md
│   ├── ARCHITECTURE.md
│   └── FILE_REFERENCE.md
└── Sources/
    └── TodoTest/
        ├── TodoTestApp.swift            # @main entry point
        ├── TodoItem.swift               # SwiftData model
        ├── TodoViewModel.swift          # Business logic + notifications
        └── ContentView.swift            # All SwiftUI views
```

---

## Quick Architecture Summary

```
TodoTestApp
  └── WindowGroup
        └── ContentView  ← reads ModelContext from environment
              └── TodoListView  ← owns @StateObject TodoViewModel
                    ├── TodoRowView  (per item)
                    └── EditTodoSheet  (sheet)

TodoViewModel  ←→  ModelContext (SwiftData)
TodoViewModel  ←→  UNUserNotificationCenter
```

See [ARCHITECTURE.md](ARCHITECTURE.md) for a full breakdown.

---

## Notification Behaviour

- Permission is requested once at first launch via a system dialog.
- A single repeating notification fires every **4 hours** whenever there is at least one pending task.
- The notification body lists the task title (1 task) or a count summary (2+ tasks).
- The reminder is automatically cancelled when all tasks are completed and rescheduled whenever task state changes.
- While the app is in the foreground, notifications still appear as banners (handled by `NotificationDelegate`).
