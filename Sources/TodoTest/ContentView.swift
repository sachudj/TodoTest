import SwiftUI
import SwiftData

// MARK: - Filter

enum TodoFilter: String, CaseIterable, Identifiable {
    case all       = "All"
    case pending   = "Pending"
    case completed = "Completed"
    var id: String { rawValue }
}

// MARK: - ContentView (environment relay)

/// Thin wrapper that reads the SwiftData ModelContext from the environment
/// and passes it into the view that owns the ViewModel.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TodoListView(modelContext: modelContext)
    }
}

// MARK: - TodoListView

struct TodoListView: View {

    @StateObject private var viewModel: TodoViewModel
    @State private var filter: TodoFilter = .all
    @FocusState private var isInputFocused: Bool

    init(modelContext: ModelContext) {
        _viewModel = StateObject(
            wrappedValue: TodoViewModel(modelContext: modelContext)
        )
    }

    // Filtered subset shown in the list.
    private var filteredTodos: [TodoItem] {
        switch filter {
        case .all:       return viewModel.todos
        case .pending:   return viewModel.todos.filter { !$0.isCompleted }
        case .completed: return viewModel.todos.filter {  $0.isCompleted }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            addTaskBar
            Divider()
            filterPicker
            Divider()

            if filteredTodos.isEmpty {
                emptyState
            } else {
                list
            }

            statusBar
        }
        .frame(minWidth: 440, minHeight: 540)
        .onAppear {
            // Bring the window to front and focus the text field.
            NSApp.activate(ignoringOtherApps: true)
            isInputFocused = true
        }
        // Edit sheet – driven by ViewModel's editingTodo binding.
        .sheet(item: $viewModel.editingTodo) { _ in
            EditTodoSheet(viewModel: viewModel)
        }
    }

    // MARK: - Add-task bar

    private var addTaskBar: some View {
        HStack(spacing: 8) {
            TextField("New task…", text: $viewModel.newTodoTitle)
                .textFieldStyle(.roundedBorder)
                .focused($isInputFocused)
                .onSubmit { viewModel.addTodo() }

            Button {
                viewModel.addTodo()
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
            }
            .buttonStyle(.borderless)
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(
                viewModel.newTodoTitle
                    .trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            )
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }

    // MARK: - Filter picker

    private var filterPicker: some View {
        Picker("Filter", selection: $filter) {
            ForEach(TodoFilter.allCases) { f in
                Text(f.rawValue).tag(f)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    // MARK: - List

    private var list: some View {
        List {
            ForEach(filteredTodos) { item in
                TodoRowView(item: item, viewModel: viewModel)
                    .listRowInsets(
                        EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12)
                    )
            }
            .onDelete { offsets in
                viewModel.deleteTodos(at: offsets, from: filteredTodos)
            }
        }
        .listStyle(.inset)
        .alternatingRowBackgrounds()
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: emptyStateIcon)
                .font(.system(size: 48))
                .foregroundStyle(.quaternary)
            Text(emptyStateMessage)
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyStateIcon: String {
        filter == .completed ? "checkmark.circle" : "tray"
    }

    private var emptyStateMessage: String {
        switch filter {
        case .all:       return "No tasks yet. Add one above!"
        case .pending:   return "No pending tasks — great work!"
        case .completed: return "No completed tasks yet."
        }
    }

    // MARK: - Status bar

    private var statusBar: some View {
        HStack {
            Text(
                "\(viewModel.pendingCount) pending · \(viewModel.completedCount) completed"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }
}

// MARK: - TodoRowView

struct TodoRowView: View {

    let item: TodoItem
    @ObservedObject var viewModel: TodoViewModel
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {

            // Completion toggle
            Button {
                viewModel.toggleCompletion(item)
            } label: {
                Image(
                    systemName: item.isCompleted
                        ? "checkmark.circle.fill" : "circle"
                )
                .foregroundStyle(item.isCompleted ? .green : .secondary)
                .font(.title3)
            }
            .buttonStyle(.plain)

            // Title + timestamp
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .strikethrough(item.isCompleted, color: .secondary)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)
                    .lineLimit(2)

                Text(
                    item.timestamp.formatted(
                        date: .abbreviated, time: .shortened
                    )
                )
                .font(.caption2)
                .foregroundStyle(.tertiary)
            }

            Spacer()

            // Hover-revealed action buttons
            if isHovered {
                HStack(spacing: 6) {
                    Button {
                        viewModel.startEditing(item)
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .help("Edit task")
                    .disabled(item.isCompleted)

                    Button(role: .destructive) {
                        viewModel.deleteTodo(item)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red.opacity(0.8))
                    .help("Delete task")
                }
                .transition(.opacity.animation(.easeInOut(duration: 0.15)))
            }
        }
        .padding(.vertical, 4)
        .onHover { isHovered = $0 }
        // Right-click context menu as an alternative
        .contextMenu {
            Button("Edit") { viewModel.startEditing(item) }
                .disabled(item.isCompleted)
            Divider()
            Button("Delete", role: .destructive) { viewModel.deleteTodo(item) }
        }
    }
}

// MARK: - EditTodoSheet

struct EditTodoSheet: View {

    @ObservedObject var viewModel: TodoViewModel

    var body: some View {
        VStack(spacing: 20) {
            Text("Edit Task")
                .font(.headline)

            TextField("Task title", text: $viewModel.editingTitle)
                .textFieldStyle(.roundedBorder)
                .frame(width: 280)
                .onSubmit { viewModel.saveEdit() }

            HStack {
                Button("Cancel") {
                    viewModel.cancelEdit()
                }

                Spacer()

                Button("Save") {
                    viewModel.saveEdit()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return, modifiers: [])
                .disabled(
                    viewModel.editingTitle
                        .trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
            }
        }
        .padding(24)
        .frame(width: 340)
    }
}
