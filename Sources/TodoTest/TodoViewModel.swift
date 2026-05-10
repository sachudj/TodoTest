import Foundation
import SwiftData
import UserNotifications

/// ViewModel that owns all business logic: CRUD operations on TodoItems
/// and scheduling of local UserNotification reminders.
@MainActor
final class TodoViewModel: ObservableObject {

    // MARK: - Published State

    @Published var todos: [TodoItem] = []
    @Published var newTodoTitle: String = ""
    @Published var editingTodo: TodoItem? = nil
    @Published var editingTitle: String = ""

    // MARK: - Private

    private let modelContext: ModelContext
    /// Nil when running as a raw executable (no .app bundle); non-nil in Xcode builds.
    private let notificationCenter: UNUserNotificationCenter?
    private let notificationID = "com.todotest.pending-reminder"

    /// How often the pending-tasks reminder fires (default: every 4 hours).
    let reminderInterval: TimeInterval = 4 * 60 * 60

    // MARK: - Init

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        // UNUserNotificationCenter.current() crashes without a bundle identifier.
        self.notificationCenter = Bundle.main.bundleIdentifier != nil
            ? UNUserNotificationCenter.current()
            : nil
        fetchTodos()
        requestNotificationPermissions()
    }

    // MARK: - Fetch

    func fetchTodos() {
        let descriptor = FetchDescriptor<TodoItem>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        do {
            todos = try modelContext.fetch(descriptor)
        } catch {
            print("[TodoViewModel] Fetch failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Add

    func addTodo() {
        let title = newTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }

        let item = TodoItem(title: title)
        modelContext.insert(item)
        save()
        newTodoTitle = ""
        fetchTodos()
        scheduleNotifications()
    }

    // MARK: - Toggle Completion

    func toggleCompletion(_ item: TodoItem) {
        item.isCompleted.toggle()
        save()
        fetchTodos()
        scheduleNotifications()
    }

    // MARK: - Edit

    func startEditing(_ item: TodoItem) {
        guard !item.isCompleted else { return }
        editingTodo = item
        editingTitle = item.title
    }

    func saveEdit() {
        guard let todo = editingTodo else { return }
        guard !todo.isCompleted else {
            cancelEdit()
            return
        }
        let title = editingTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        todo.title = title
        save()
        cancelEdit()
        fetchTodos()
    }

    func cancelEdit() {
        editingTodo = nil
        editingTitle = ""
    }

    // MARK: - Delete

    func deleteTodo(_ item: TodoItem) {
        modelContext.delete(item)
        save()
        fetchTodos()
        scheduleNotifications()
    }

    /// Deletes items by offsets within a given source array (supports filtered lists).
    func deleteTodos(at offsets: IndexSet, from source: [TodoItem]) {
        offsets.map { source[$0] }.forEach { modelContext.delete($0) }
        save()
        fetchTodos()
        scheduleNotifications()
    }

    // MARK: - Computed Counts

    var pendingCount: Int   { todos.filter { !$0.isCompleted }.count }
    var completedCount: Int { todos.filter {  $0.isCompleted }.count }

    // MARK: - Persistence

    private func save() {
        do {
            try modelContext.save()
        } catch {
            print("[TodoViewModel] Save failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Notifications

    /// Requests UNUserNotificationCenter authorization on first launch.
    func requestNotificationPermissions() {
        guard let notificationCenter else { return }
        notificationCenter.requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, error in
            if let error {
                print("[TodoViewModel] Notification auth error: \(error.localizedDescription)")
                return
            }
            guard granted else { return }
            Task { @MainActor [weak self] in
                self?.scheduleNotifications()
            }
        }
    }

    /// Cancels any existing reminder and schedules a new repeating one
    /// if there are pending (incomplete) todos.
    func scheduleNotifications() {
        guard let notificationCenter else { return }
        let pending = todos.filter { !$0.isCompleted }

        // Always remove the current request first so we start fresh.
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [notificationID])
        guard !pending.isEmpty else { return }

        let content = UNMutableNotificationContent()
        content.title = "Todo Reminder"
        content.sound = .default
        content.body = pending.count == 1
            ? "You have 1 pending task: \"\(pending[0].title)\""
            : "You have \(pending.count) pending tasks. Keep it up!"

        // Fires after `reminderInterval` and repeats on the same cadence.
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: reminderInterval,
            repeats: true
        )
        let request = UNNotificationRequest(
            identifier: notificationID,
            content: content,
            trigger: trigger
        )

        notificationCenter.add(request) { error in
            if let error {
                print("[TodoViewModel] Failed to schedule notification: \(error.localizedDescription)")
            }
        }
    }
}
