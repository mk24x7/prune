import XCTest
@testable import PruneCore

final class ExcludedFoldersTests: XCTestCase {
    func testCoversFolderAndContentsOnComponentBoundaries() {
        let excluded = ExcludedFolders(["/Users/me/Windows PC/"])
        XCTAssertTrue(excluded.covers("/Users/me/Windows PC"))
        XCTAssertTrue(excluded.covers("/Users/me/Windows PC/K/share"))
        XCTAssertFalse(excluded.covers("/Users/me/Windows PC 2"))
        XCTAssertFalse(excluded.covers("/Users/me"))
        XCTAssertFalse(ExcludedFolders().covers("/Users/me"))
        XCTAssertTrue(ExcludedFolders(["/"]).covers("/Users/me"))
    }

    func testProtectsArtifactsThatContainAnExcludedFolder() {
        let excluded = ExcludedFolders(["/code/app/build/keep"])
        XCTAssertTrue(excluded.protects("/code/app/build"))
        XCTAssertTrue(excluded.protects("/code/app/build/keep/x"))
        XCTAssertFalse(excluded.protects("/code/app/build/other"))
        XCTAssertFalse(excluded.protects("/code/app/node_modules"))
    }

    func testListStaysMinimalAndSorted() {
        var excluded = ExcludedFolders(["/b/child", "/a", "/a/", "/a/nested", "relative"])
        XCTAssertEqual(excluded.paths, ["/a", "/b/child"])
        excluded.add(["/b"])
        XCTAssertEqual(excluded.paths, ["/a", "/b"], "adding a parent replaces its children")
        excluded.remove("/a")
        XCTAssertEqual(excluded.paths, ["/b"])
    }

    func testScannerNeverListsAnExcludedFolder() throws {
        let tree = try TempTree([
            "app/node_modules/x": .file("x"),
            "Windows PC/K/app/node_modules/x": .file("x"),
            "Windows PC 2/app/node_modules/x": .file("x"),
            "work/skip/deep/node_modules/x": .file("x"),
            "work/node_modules/x": .file("x"),
        ])
        let defs = try Definitions.load()
        let excluded = ExcludedFolders([tree.path("Windows PC"), tree.path("work/skip")])
        let result = Scanner().scan(
            root: tree.root, types: defs.projectTypes, rules: defs.scan, includeHidden: false,
            home: tree.root, extraSkipPaths: excluded.urls, onProgress: { _ in }, onFound: { _, _, _ in })
        XCTAssertEqual(Set(result.found.map { tree.relative($0.url) }),
                       ["app/node_modules", "Windows PC 2/app/node_modules", "work/node_modules"])
        // root, app, Windows PC 2, Windows PC 2/app, work
        XCTAssertEqual(result.scannedCount, 5)
    }
}
