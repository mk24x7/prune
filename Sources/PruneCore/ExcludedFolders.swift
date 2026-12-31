import Foundation

/// Folders the user never wants scanned or cleaned, together with everything
/// inside them.
///
/// Paths are normalised lexically, without touching the disk, so a folder on a
/// network volume that is slow or offline can be listed and matched safely.
/// The list is kept minimal: a folder inside another excluded one is dropped.
public struct ExcludedFolders: Equatable, Sendable {
    public private(set) var paths: [String] = []

    public init(_ paths: [String] = []) {
        add(paths)
    }

    public var isEmpty: Bool { paths.isEmpty }
    public var count: Int { paths.count }

    /// Folder URLs for `Scanner.scan(extraSkipPaths:)`.
    public var urls: Set<URL> {
        Set(paths.map { URL(fileURLWithPath: $0, isDirectory: true) })
    }

    public mutating func add(_ newPaths: [String]) {
        for path in newPaths where path.hasPrefix("/") {
            let path = Self.normalize(path)
            if covers(path) { continue }
            paths.removeAll { Self.isSameOrInside($0, folder: path) }
            paths.append(path)
        }
        paths.sort { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    public mutating func remove(_ path: String) {
        paths.removeAll { $0 == path }
    }

    /// True when `path` is an excluded folder or lies inside one.
    public func covers(_ path: String) -> Bool {
        let path = Self.normalize(path)
        return paths.contains { Self.isSameOrInside(path, folder: $0) }
    }

    /// True when removing `path` would remove excluded content: it is covered,
    /// or it contains an excluded folder.
    public func protects(_ path: String) -> Bool {
        let path = Self.normalize(path)
        return paths.contains {
            Self.isSameOrInside(path, folder: $0) || Self.isSameOrInside($0, folder: path)
        }
    }

    private static func normalize(_ path: String) -> String {
        URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL.path
    }

    /// Compares whole path components, so /a/bc is not inside /a/b.
    private static func isSameOrInside(_ path: String, folder: String) -> Bool {
        path == folder || path.hasPrefix(folder.hasSuffix("/") ? folder : folder + "/")
    }
}
