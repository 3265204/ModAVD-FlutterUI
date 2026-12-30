import Darwin
import Foundation
import Security

/// The frontend ships only the Maa adapter. The external HTTP manager
/// belongs to the explicitly selected workspace.
enum BundledTools {
    static func maaHelper(in app: URL = Bundle.main.bundleURL) throws -> URL {
        let bundle = try canonicalNode(app, directory: true)
        let candidate = bundle.appendingPathComponent("Contents/Resources/Tools/maa-adb")
        let helper = try canonicalNode(candidate)
        guard helper.path == candidate.path else { throw BridgeFailure.bundle }
        _ = try verify(bundle, role: "org.modavd.flutter")
        _ = try verify(helper, role: "org.modavd.maa-adb")
        return helper
    }

    /// A manually started manager need not be the first launch candidate.
    /// Verify the matching role once, then pin its canonical path for later requests.
    static func matchingOwner(pid: Int32, port: Int32, root: String, candidates: [String]) -> String? {
        guard root.hasPrefix("/"), !root.utf8.contains(0) else { return nil }
        for path in candidates where path.hasPrefix("/") && !path.utf8.contains(0) {
            guard let binary = try? canonicalNode(URL(fileURLWithPath: path)),
                  managerOwner(pid, port, binary.path),
                  let binding = try? prepare(root: root, executable: path),
                  binding["executable"] == binary.path else { continue }
            return binary.path
        }
        return nil
    }

    static func prepare(root: String, executable: String) throws -> [String: String] {
        let folder = try canonicalNode(URL(fileURLWithPath: root, isDirectory: true), directory: true)
        let binary = try canonicalNode(URL(fileURLWithPath: executable))
        let rootPrefix = folder.path + "/"
        let info = try attributes(binary)
        guard info.st_mode & 0o022 == 0 else { throw BridgeFailure.bundle }
        var result = ["executable": binary.path]
        // AppKit and Security.framework may need removable-volume consent
        // before a display on an external workspace can authenticate its
        // manager. Allow one explicit directory link to a user-only install.
        // The executable and app themselves are never symlinks.
        let program: URL
        if binary.path.hasPrefix(rootPrefix) {
            program = folder
        } else {
            #if LOCAL_PEER
            let link = URL(fileURLWithPath: root, isDirectory: true)
                .appendingPathComponent(".modavd-manager.noindex/ModAVD")
            let local = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
                .appendingPathComponent("Library/Application Support/ModAVD/Manager.noindex", isDirectory: true)
            program = try canonicalNode(local, directory: true)
            let directory = try attributes(program, directory: true)
            guard link.path == executable, binary.path == program.appendingPathComponent("ModAVD").path,
                  directory.st_uid == geteuid(), directory.st_mode & 0o777 == 0o700,
                  info.st_uid == geteuid() else { throw BridgeFailure.bundle }
            #else
            throw BridgeFailure.bundle
            #endif
        }
        switch binary.path.dropFirst(program.path.count + 1) {
        case "ModAVD.app/Contents/MacOS/ModAVD":
            _ = try verify(folder.appendingPathComponent("ModAVD.app"), role: "org.modavd.manager")
        case "tools/modavd-manager":
            _ = try verify(binary, role: "org.modavd.manager-cli")
        case "ModAVD":
            let manager = try verify(binary, role: "org.modavd.cli")
            let relative = ".modavd-window.noindex/NextDisplay.app"
            let candidate = program.appendingPathComponent(relative)
            guard let display = try? canonicalNode(candidate, directory: true),
                  candidate.path == display.path else { return result }
            let hash = try verify(display, role: "org.modavd.NextDisplay.lab")
            result["display"] = relative
            #if LOCAL_PEER
            if let peer = localPeer(manager, hash) {
                result["peer"] = peer
            }
            #else
            _ = (manager, hash)
            #endif
            // Without a local manifest Manager requires Developer ID for both peers.
        default:
            throw BridgeFailure.bundle
        }
        return result
    }

    private static func verify(_ url: URL, role: String) throws -> Data {
        let flags = SecCSFlags(rawValue: 0)
        var code: SecStaticCode?
        var data: CFDictionary?
        guard SecStaticCodeCreateWithPath(url as CFURL, flags, &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSStrictValidate), nil) == errSecSuccess,
              SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &data) == errSecSuccess,
              let info = data as? [String: Any], info[kSecCodeInfoIdentifier as String] as? String == role,
              let hash = info[kSecCodeInfoUnique as String] as? Data, hash.count == 20
        else { throw BridgeFailure.bundle }
        return hash
    }

    #if LOCAL_PEER
    /// Reuse only an exact pair previously issued by the local builder. No
    /// labels in Info.plist, second index, inherited overrides or re-issuance.
    private static func localPeer(_ manager: Data, _ display: Data) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(PATH_MAX))
        let length = confstr(_CS_DARWIN_USER_TEMP_DIR, &buffer, buffer.count)
        guard length > 1, length <= buffer.count, manager != display else { return nil }
        // Foundation can abbreviate /private/var to /var even after
        // resolvingSymlinksInPath(). Use the same POSIX path as Manager.
        var resolved = [CChar](repeating: 0, count: Int(PATH_MAX))
        guard realpath(buffer, &resolved) != nil else { return nil }
        let path = String(cString: resolved)
        let root = URL(fileURLWithPath: path, isDirectory: true)
        guard path.hasPrefix("/private/var/folders/"),
              let info = try? attributes(root, directory: true),
              info.st_uid == geteuid(), info.st_mode & 0o777 == 0o700,
              let entries = try? FileManager.default.contentsOfDirectory(atPath: root.path) else { return nil }
        let pins = [manager, display].map { $0.map { String(format: "%02x", $0) }.joined() + "\n" }.joined()
        let expected = Data(pins.utf8)
        for name in entries where name.range(of: #"^mv\.peer\.[a-f0-9]{16}$"#, options: .regularExpression) != nil {
            if (try? readRegular(root.appendingPathComponent(name), limit: 82, privateFile: true)) == expected {
                return String(name.suffix(16))
            }
        }
        return nil
    }
    #endif

}
