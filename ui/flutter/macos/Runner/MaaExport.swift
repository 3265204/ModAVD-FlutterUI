import Darwin
import Foundation

enum MaaExport {
    static func write(_ request: Object, helper: URL) throws -> Object {
        guard let path = request["path"] as? String, let parent = request["parent"] as? String,
              parent.hasPrefix("/"), parent.unicodeScalars.allSatisfy({
                  CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "/._-")).contains($0)
              }) else { throw BridgeFailure.export }
        guard let (base, _) = try? WorkspaceFiles.checkedRoot(parent) else {
            throw BridgeFailure.export
        }
        let binding = try MaaBinding(WorkspaceFiles(path), request: request)
        try binding.checkDevice()

        let name = "modavd-\(binding.port)-\(binding.slot)"
        let destination = base.appendingPathComponent(name, isDirectory: true)
        let adb = destination.appendingPathComponent("adb").path
        let profile: Object = [
            "connection": ["preset": "ADB", "adb_path": adb,
                           "address": binding.serial, "config": "CompatMac"],
            "instance_options": ["touch_mode": "ADB"],
        ]
        let controller: Object = [
            "controller": ["name": "ADB"],
            "adb": ["name": "ModAVD \(binding.slot)", "adb_path": adb, "address": binding.serial],
        ]
        let staging = base.appendingPathComponent(".modavd-\(UUID().uuidString)", isDirectory: true)
        guard mkdir(staging.path, 0o700) == 0 else { throw BridgeFailure.export }
        var committed = false
        defer { if !committed { try? FileManager.default.removeItem(at: staging) } }
        func save(_ name: String, _ data: Data) throws {
            let file = staging.appendingPathComponent(name)
            try data.write(to: file, options: .withoutOverwriting)
            guard chmod(file.path, 0o600) == 0 else { throw BridgeFailure.export }
        }
        try save("connection.json", JSONEncoder().encode(binding))
        for (file, value) in [("\(name).json", profile), ("MaaFramework.json", controller)] {
            try save(file, JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys]))
        }
        let target = staging.appendingPathComponent("adb")
        try FileManager.default.copyItem(at: helper, to: target)
        guard chmod(target.path, 0o700) == 0 else { throw BridgeFailure.export }
        // Compare just the selected binding after the probe. No script
        // regeneration and no reference to a stale inventory snapshot.
        try binding.validate()
        guard renamex_np(staging.path, destination.path, UInt32(RENAME_EXCL)) == 0 else {
            throw errno == EEXIST ? BridgeFailure.exists : BridgeFailure.export
        }
        committed = true
        return ["path": adb, "serial": binding.serial]
    }
}
