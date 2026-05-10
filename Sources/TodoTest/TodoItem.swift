import Foundation
import SwiftData

/// Represents a single to-do item stored via SwiftData.
@Model
final class TodoItem {

    @Attribute(.unique) var id: UUID
    var title: String
    var isCompleted: Bool
    var timestamp: Date

    init(title: String, isCompleted: Bool = false) {
        self.id = UUID()
        self.title = title
        self.isCompleted = isCompleted
        self.timestamp = Date()
    }
}
