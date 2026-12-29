import Foundation

enum PlayCover {
    static let websites = Set([
        "https://ak.hypergryph.com/",
        "https://endfield.hypergryph.com/",
        "https://re.bluepoch.com/",
    ])
    static let known = Set([
        "com.hypergryph.arknights",
        "com.hypergryph.endfield",
        "com.bluepoch.m.reverse1999",
    ])

    /// Only when the user opens the game picker. A display name is not an
    /// identifier. Never follow links, recurse, or inspect a game container.
    static func discover(in root: URL) -> [String] {
        guard root.resolvingSymlinksInPath().path == root.path,
              (try? attributes(root, directory: true)) != nil,
              let children = try? FileManager.default.contentsOfDirectory(
                  at: root, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
        else { return [] }
        var result = Set<String>()
        for url in children where url.pathExtension.lowercased() == "app" {
            guard (try? attributes(url, directory: true)) != nil,
                  let data = try? readRegular(url.appendingPathComponent("Info.plist"), limit: 2 << 20),
                  let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? Object,
                  let bundle = info["CFBundleIdentifier"] as? String, known.contains(bundle) else { continue }
            result.insert(bundle)
        }
        return result.sorted()
    }
}
