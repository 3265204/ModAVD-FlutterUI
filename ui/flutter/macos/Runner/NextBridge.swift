import Cocoa
import FlutterMacOS
import UniformTypeIdentifiers

/// Native boundary limited to Finder, the signed toolchain, and local files.
/// All views, operation flows, responses and translations live in Flutter.
final class NextBridge {
    private let queue = DispatchQueue(label: "org.modavd.flutter.files", qos: .userInitiated)
    private lazy var tools = Result { try BundledTools() }
    private weak var window: NSWindow?
    private let channel: FlutterMethodChannel

    init(_ view: FlutterViewController, window: NSWindow) {
        self.window = window
        channel = FlutterMethodChannel(name: "modavd/next", binaryMessenger: view.engine.binaryMessenger)
        channel.setMethodCallHandler { [weak self] call, reply in
            self?.handle(call, reply: reply)
        }
    }

    func dispatchShortcut(_ key: String) {
        channel.invokeMethod("shortcut", arguments: key)
    }

    private func handle(_ call: FlutterMethodCall, reply: @escaping FlutterResult) {
        let request = (call.arguments as? String).flatMap { try? jsonObject(Data($0.utf8)) } ?? [:]
        switch call.method {
        case "chooseWorkspace", "chooseApk", "chooseExport":
            guard let window, window.attachedSheet == nil else { reply(nil); return }
            let panel = NSOpenPanel()
            let file = call.method == "chooseApk"
            panel.canChooseDirectories = !file
            panel.canChooseFiles = file
            panel.canCreateDirectories = call.method == "chooseExport"
            panel.allowsMultipleSelection = false
            panel.resolvesAliases = false
            if file, let type = UTType(filenameExtension: "apk") { panel.allowedContentTypes = [type] }
            panel.beginSheetModal(for: window) { result in
                guard result == .OK, let url = panel.url, url.isFileURL else { reply(nil); return }
                // Preserve the selected APK path: never resolve a final symlink.
                let path = file ? url.path : url.resolvingSymlinksInPath().path
                reply(Self.encoded(["path": path]))
            }
        case "website":
            guard let address = request["url"] as? String, PlayCover.websites.contains(address),
                  let url = URL(string: address), NSWorkspace.shared.open(url) else {
                reply(Self.failure(.failed))
                return
            }
            reply(nil)
        default:
            let method = call.method
            queue.async {
                do {
                    let value = try self.perform(method, request)
                    DispatchQueue.main.async { reply(Self.encoded(value)) }
                } catch {
                    let fallback: BridgeFailure = method == "exportMaa" ? .export : .failed
                    let reason = error as? BridgeFailure ?? fallback
                    DispatchQueue.main.async { reply(Self.failure(reason)) }
                }
            }
        }
    }

    private static func encoded(_ value: Object) -> Any {
        guard let bytes = try? JSONSerialization.data(withJSONObject: value),
              let text = String(data: bytes, encoding: .utf8) else { return failure(.invalid) }
        return text
    }

    private static func failure(_ reason: BridgeFailure) -> FlutterError {
        FlutterError(code: reason.rawValue, message: nil, details: nil)
    }

    private func perform(_ method: String, _ request: Object) throws -> Object {
        let home = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        let prefs = home.appendingPathComponent("Library/Application Support/org.modavd.flutter/workspace.json")
        let path = request["path"] as? String ?? ""
        switch method {
        case "preferences":
            guard FileManager.default.fileExists(atPath: prefs.path) else { return [:] }
            guard let bytes = try? readRegular(prefs, limit: 1 << 20, privateFile: true),
                  let value = try? jsonObject(bytes) else { throw BridgeFailure.preferences }
            return value
        case "save":
            guard try WorkspaceFiles.checkedRoot(path).1 == request["id"] as? String else {
                throw BridgeFailure.workspace
            }
            let folder = prefs.deletingLastPathComponent()
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                        attributes: [.posixPermissions: 0o700])
                let info = try attributes(folder, directory: true)
                let bytes = try JSONSerialization.data(withJSONObject: request)
                guard info.st_uid == geteuid(), info.st_mode & 0o077 == 0, bytes.count <= 1 << 20 else {
                    throw BridgeFailure.preferences
                }
                try bytes.write(to: prefs, options: .atomic)
                guard chmod(prefs.path, 0o600) == 0 else { throw BridgeFailure.preferences }
            } catch { throw BridgeFailure.preferences }
            return [:]
        case "inspect":
            let files = try WorkspaceFiles(path)
            return ["id": files.id, "births": files.births]
        case "validate":
            guard try WorkspaceFiles.checkedRoot(path).1 == request["id"] as? String else {
                throw BridgeFailure.workspace
            }
            return try tools.get().validated()
        case "playCover":
            let root = home.appendingPathComponent("Library/Containers/io.playcover.PlayCover/Applications")
            return ["bundles": PlayCover.discover(in: root)]
        case "exportMaa":
            let current = try tools.get()
            _ = try current.validated()
            return try MaaExport.write(request, helper: current.helper)
        default:
            throw BridgeFailure.invalid
        }
    }
}
