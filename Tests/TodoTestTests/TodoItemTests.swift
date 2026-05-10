import XCTest
@testable import TodoTest

final class TodoItemTests: XCTestCase {

    func testInit_setsDefaults() {
        let before = Date()
        let item = TodoItem(title: "Buy milk")
        let after = Date()

        XCTAssertFalse(item.title.isEmpty)
        XCTAssertEqual(item.title, "Buy milk")
        XCTAssertFalse(item.isCompleted)
        XCTAssertNotNil(item.id)
        XCTAssertGreaterThanOrEqual(item.timestamp, before)
        XCTAssertLessThanOrEqual(item.timestamp, after)
    }

    func testInit_allowsCompletedStateOverride() {
        let item = TodoItem(title: "Already done", isCompleted: true)

        XCTAssertEqual(item.title, "Already done")
        XCTAssertTrue(item.isCompleted)
    }

    func testInit_createsUniqueIdentifiers() {
        let first = TodoItem(title: "Task A")
        let second = TodoItem(title: "Task B")

        XCTAssertNotEqual(first.id, second.id)
    }
}
