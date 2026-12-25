import XCTest
@testable import SciToolbox

final class BackupArchiveTests: XCTestCase {

    func testRoundTripIncludesImportedFiles() throws {
        let detail = OfflineDetail(
            headerTitle: "sample.fasta",
            headerSubtitle: "FASTA · 2 entries",
            sections: [],
            sourceUrl: nil,
            capturedAt: Date(timeIntervalSince1970: 0)
        )
        let imported = ImportedFile(
            id: "file-1",
            name: "sample.fasta",
            format: "fasta",
            entryCount: 2,
            detail: detail
        )
        let archive = BackupArchive(
            favorites: [],
            history: [],
            collections: [],
            resultSets: [],
            importedFiles: [imported],
            settings: ["appearance": "dark"],
            exportedAt: Date(timeIntervalSince1970: 0)
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(archive)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(BackupArchive.self, from: data)

        XCTAssertEqual(decoded.importedFiles.count, 1)
        XCTAssertEqual(decoded.importedFiles.first?.name, "sample.fasta")
        XCTAssertEqual(decoded.importedFiles.first?.entryCount, 2)
        XCTAssertEqual(decoded.settings["appearance"], "dark")
    }

    func testLegacyArchiveWithoutImportedFilesDecodes() throws {
        let json = """
        {
          "schemaVersion": 1,
          "exportedAt": "2026-12-25T00:00:00Z",
          "favorites": [],
          "history": [],
          "collections": [],
          "resultSets": [],
          "settings": {}
        }
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(BackupArchive.self, from: Data(json.utf8))

        XCTAssertTrue(decoded.importedFiles.isEmpty)
        XCTAssertTrue(decoded.resultSets.isEmpty)
    }
}
