import XCTest

@MainActor
final class PeopleStoreTests: XCTestCase {
    func testUpsertPersistsPersonAndLoadsItIntoTheListStore() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let fileURL = directory.appendingPathComponent("people.json")
        defer { try? FileManager.default.removeItem(at: directory) }

        let firstStore = PeopleStore(storageURL: fileURL)
        var person = Person()
        person.name = "健太 若狹"
        person.company = "つながり株式会社"
        person.email = "kenta@example.com"
        firstStore.upsert(person)

        XCTAssertEqual(firstStore.people.count, 1)
        XCTAssertEqual(firstStore.people.first?.name, "健太 若狹")
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))

        let reloadedStore = PeopleStore(storageURL: fileURL)
        XCTAssertEqual(reloadedStore.people.count, 1)
        XCTAssertEqual(reloadedStore.people.first?.name, "健太 若狹")
        XCTAssertEqual(reloadedStore.people.first?.email, "kenta@example.com")
    }

    func testUpsertUpdatesExistingPersonInsteadOfCreatingDuplicate() throws {
        let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let store = PeopleStore(storageURL: fileURL)
        var person = Person()
        person.name = "最初の名前"
        store.upsert(person)
        person.name = "更新後の名前"
        store.upsert(person)

        XCTAssertEqual(store.people.count, 1)
        XCTAssertEqual(store.people.first?.name, "更新後の名前")
    }
}
