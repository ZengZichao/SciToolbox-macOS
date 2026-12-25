import XCTest
@testable import SciToolbox

final class LocalSearchTests: XCTestCase {

    private func makeStore() -> SQLiteStore {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("scitoolbox-search-tests-\(UUID().uuidString)", isDirectory: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }
        return SQLiteStore(path: dir.appendingPathComponent("search.db").path)
    }

    func testFTSQueryPrefixAndBody() {
        let store = makeStore()
        store.upsert(kind: "favorite", toolId: "uniprot", itemId: "P12345",
                     title: "Hemoglobin alpha", body: "oxygen transport", note: "important")

        XCTAssertEqual(store.count(), 1)
        XCTAssertEqual(store.query("Hemo").first?.itemId, "P12345")
        XCTAssertEqual(store.query("transport").first?.itemId, "P12345")
        XCTAssertEqual(store.query("important").first?.itemId, "P12345")
        XCTAssertTrue(store.query("nonexistent").isEmpty)
    }

    func testCJKQueryFallsBackToLike() {
        let store = makeStore()
        store.upsert(kind: "collection", toolId: "uniprot", itemId: "Q9",
                     title: "血红蛋白 阿尔法", body: "氧气 运输", note: "重要")

        XCTAssertEqual(store.query("血红").first?.itemId, "Q9")
    }

    func testRemoveAllKind() {
        let store = makeStore()
        store.upsert(kind: "favorite", toolId: "uniprot", itemId: "P1", title: "One", body: "", note: nil)
        store.upsert(kind: "resultset", toolId: "pdb", itemId: "1ABC", title: "Two", body: "", note: nil)
        store.removeAll(kind: "favorite")
        XCTAssertEqual(store.count(), 1)
        XCTAssertEqual(store.query("Two").first?.itemId, "1ABC")
    }
}
