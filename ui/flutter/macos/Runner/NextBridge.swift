import Cocoa
import FlutterMacOS

/// macOS-only file operations and the shared backend's owner verification.
/// Manager actions use the same API v1 transport as other desktops.
final class NextBridge {
    private let queue = DispatchQueue(label: "org.modavd.flutter.files", qos: .userInitiated)
    private let channel, owner, frame: FlutterMethodChannel

    init(_ view: FlutterViewController, window: NSWindow) {
        let messenger = view.engine.binaryMessenger
        channel = FlutterMethodChannel(name: "modavd/next", binaryMessenger: messenger)
        owner = FlutterMethodChannel(name: "modavd/owner", binaryMessenger: messenger)
        frame = FlutterMethodChannel(name: "modavd/frame", binaryMessenger: messenger)
        frame.setMethodCallHandler { [weak window] call, reply in
            DispatchQueue.main.async { [weak window] in
                reply(Self.frameResult(call, window: window, open: NSWorkspace.shared.open))
            }
        }
        for api in [owner, channel] {
            api.setMethodCallHandler { [weak self] call, reply in
                self?.handle(call, reply: reply)
            }
        }
    }

    static func frameResult(_ call: FlutterMethodCall, window: NSWindow?, open: (URL) -> Bool) -> Any {
        switch call.method {
        case "openFlutterUiReleases":
            return open(URL(string: "https://github.com/ModAVD/ModAVD-FlutterUI/releases")!)
        case "openOfficialInstall":
            return open(URL(string: "https://github.com/ModAVD/ModAVD/releases")!)
        case "setAppearance":
            if let dark = (call.arguments as? Object)?["dark"] as? Bool {
                window?.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            }
            return false // The Dart result describes Mica, not the title bar.
        default:
            return FlutterMethodNotImplemented
        }
    }

    func dispatchShortcut(_ key: String) {
        channel.invokeMethod("shortcut", arguments: key)
    }

    private func handle(_ call: FlutterMethodCall, reply: @escaping FlutterResult) {
        if call.method == "website" {
            guard let address = call.arguments as? String, PlayCover.websites.contains(address),
                  let url = URL(string: address), NSWorkspace.shared.open(url) else {
                reply(FlutterError(code: "failed", message: nil, details: nil))
                return
            }
            reply(nil)
            return
        }
        queue.async {
            do {
                let value = try self.perform(call)
                DispatchQueue.main.async { reply(value) }
            } catch {
                let reason = error as? BridgeFailure ?? (call.method == "exportMaa" ? .export : .failed)
                DispatchQueue.main.async { reply(FlutterError(code: reason.rawValue, message: nil, details: nil)) }
            }
        }
    }

    private func perform(_ call: FlutterMethodCall) throws -> Any {
        switch call.method {
        case "match":
            guard let args = call.arguments as? [Any], args.count == 4,
                  let pid = args[0] as? Int32, let port = args[1] as? Int32,
                  let root = args[2] as? String, let paths = args[3] as? [String] else { throw BridgeFailure.invalid }
            return BundledTools.matchingOwner(pid: pid, port: port, root: root, candidates: paths) ?? ""
        case "check":
            guard let args = call.arguments as? [Any], args.count == 3,
                  let pid = args[0] as? Int32, let port = args[1] as? Int32,
                  let path = args[2] as? String, !path.utf8.contains(0) else { return false }
            return managerOwner(pid, port, path)
        case "prepare":
            guard let args = call.arguments as? [String], args.count == 2 else { throw BridgeFailure.invalid }
            return try BundledTools.prepare(root: args[0], executable: args[1])
        case "identity":
            guard let path = call.arguments as? String else { throw BridgeFailure.invalid }
            return try WorkspaceFiles.checkedRoot(path).1
        case "playCover":
            let home = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
            return PlayCover.discover(in: home.appendingPathComponent("Library/Containers/io.playcover.PlayCover/Applications"))
        case "exportMaa":
            guard let request = call.arguments as? Object else { throw BridgeFailure.invalid }
            return try MaaExport.write(request, helper: BundledTools.maaHelper())
        default:
            return FlutterMethodNotImplemented
        }
    }
}
