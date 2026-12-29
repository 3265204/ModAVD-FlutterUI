import Darwin
import Foundation
import Security

/// Signed tools are peers of this runner, never looked up in the chosen root.
struct BundledTools {
    let cli, helper: URL
    private let cliStamp, helperStamp: String
    private let peer: String?

    init() throws {
        let app = Bundle.main.bundleURL
        let directory = app.appendingPathComponent("Contents/Resources/Tools")
        cli = directory.appendingPathComponent("modavd")
        helper = directory.appendingPathComponent("maa-adb")
        guard cli.path == cli.resolvingSymlinksInPath().path,
              helper.path == helper.resolvingSymlinksInPath().path else { throw BridgeFailure.bundle }
        _ = try Self.verify(app, role: "org.modavd.flutter")
        let manager = try Self.verify(cli, role: "org.modavd.cli")
        _ = try Self.verify(helper, role: "org.modavd.maa-adb")
        cliStamp = stamp(try attributes(cli))
        helperStamp = stamp(try attributes(helper))
        #if LOCAL_PEER
        let display = try Self.verify(directory.appendingPathComponent("NextDisplay.app"),
                                      role: "org.modavd.NextDisplay.lab")
        peer = Self.localPeer(manager, display)
        #else
        peer = nil
        #endif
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

    func validated() throws -> Object {
        guard let one = try? attributes(cli), stamp(one) == cliStamp,
              let two = try? attributes(helper), stamp(two) == helperStamp else { throw BridgeFailure.bundle }
        var result: Object = ["cli": cli.path, "home": NSHomeDirectory()]
        if let peer { result["peer"] = peer }
        return result
    }
}
