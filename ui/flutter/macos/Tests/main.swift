import Darwin
import Foundation

func check(_ ok: @autoclosure () throws -> Bool, _ message: String) throws {
    if try !ok() { fatalError(message) }
}

let fm = FileManager.default
let folder = fm.temporaryDirectory.resolvingSymlinksInPath()
    .appendingPathComponent("next-tests-\(UUID().uuidString)", isDirectory: true)
try fm.createDirectory(at: folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
defer { try? fm.removeItem(at: folder) }
let root = folder.appendingPathComponent("测试 workspace", isDirectory: true)
let tools = root.appendingPathComponent("sdk/platform-tools", isDirectory: true)
let exe = tools.appendingPathComponent("adb")
let meta = root.appendingPathComponent("mas-avd.json")
try fm.createDirectory(at: tools, withIntermediateDirectories: true)

let script = """
#!/bin/sh
test "$1" = -H && test "$2" = 127.0.0.1 && test "$3" = -P && test "$4" = 31149 || exit 3
test "$5" = -s && test "$6" = emulator-31100 && test -z "$ADB_SERVER_SOCKET" || exit 4
case "$7" in
    get-state) echo device ;;
    shell) printf %s "$8" ;;
    devices) printf 'List of devices attached\\nemulator-31100\\tdevice\\nemulator-31110\\tdevice\\n\\n' ;;
    version) echo 'Android Debug Bridge' ;;
    *) exit 5 ;;
esac
"""
try Data(script.utf8).write(to: exe)
chmod(exe.path, 0o700)
var config: Object = [
    "instances": ["0": ["createdAt": "first", "engine": "next"]],
    "portBase": 31100, "adbServerPort": 31150, "scriptAdbServerPort": 31149,
]
func rewrite() throws {
    try JSONSerialization.data(withJSONObject: config).write(to: meta, options: .atomic)
}
try rewrite()
let request: Object = [
    "path": root.path, "parent": folder.path, "id": try WorkspaceFiles(root.path).id,
    "slot": 0, "created": "first", "serial": "emulator-31100", "address": "127.0.0.1:31101",
    "adb_exe": exe.path, "port_base": 31100, "adb_server_port": 31150, "script_adb_server_port": 31149,
]
let helper = URL(fileURLWithPath: CommandLine.arguments[1])
let result = try MaaExport.write(request, helper: helper)
let proxy = folder.appendingPathComponent("modavd-31149-0/adb")
try check(result["path"] as? String == proxy.path && result["serial"] as? String == "emulator-31100", "pair")
do {
    _ = try MaaExport.write(request, helper: helper)
    fatalError("export overwrote an existing connection")
} catch BridgeFailure.exists {}
for name in ["MaaFramework.json", "modavd-31149-0.json", "connection.json"] {
    _ = try jsonObject(readRegular(proxy.deletingLastPathComponent().appendingPathComponent(name),
                                   limit: 16384, privateFile: true))
}
func run(_ args: [String], _ expected: String?) throws {
    let process = Process(), pipe = Pipe()
    process.executableURL = proxy
    process.environment = ["ADB_SERVER_SOCKET": "unrelated"]
    process.arguments = args
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()
    let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    if let expected {
        try check(process.terminationStatus == 0 && output == expected, "unexpected output for \(args)")
    } else {
        try check(process.terminationStatus != 0 && output.isEmpty, "accepted \(args)")
    }
}
let selected = ["-s", "emulator-31100"]
try run(["devices", "-l"], "List of devices attached\nemulator-31100\tdevice\n\n")
try run(["connect", "emulator-31100"], "already connected to emulator-31100\n")
try run(["version"], "Android Debug Bridge\n")
try run(selected + ["shell", "a b"], "a b")
for args in [["kill-server"], ["-P", "5037"], ["-s", "emulator-31110", "shell", "wrong"],
             ["devices", "-P", "5037"], selected + ["kill-server"]] {
    try run(args, nil)
}
config["instances"] = ["0": ["createdAt": "first", "engine": "next"],
                       "1": ["title": "changed", "createdAt": "unrelated", "engine": "next"]]
try rewrite()
try run(selected + ["get-state"], "device\n")
for (field, value) in [("scriptAdbServerPort", 5037 as Any), ("adbServerPort", 31149),
                       ("portBase", 32000), ("sdkRoot", "other"), ("shareDefaultAdbServer", true),
                       ("instances", ["0": ["createdAt": "second", "engine": "next"]]),
                       ("instances", ["0": ["createdAt": "first", "engine": "classic"]])] {
    let old = config[field]
    config[field] = value
    try rewrite()
    try run(selected + ["get-state"], nil)
    config[field] = old
}
try rewrite()
try run(selected + ["get-state"], "device\n")
try Data(script.utf8).write(to: exe, options: .atomic)
chmod(exe.path, 0o700)
try run(selected + ["get-state"], nil)
let saved = root.appendingPathComponent("other")
try fm.moveItem(at: meta, to: saved)
try fm.createSymbolicLink(at: meta, withDestinationURL: saved)
try check((try? WorkspaceFiles(root.path)) == nil, "linked config")
let games = folder.appendingPathComponent("Applications", isDirectory: true)
let named = games.appendingPathComponent("Display name.app", isDirectory: true)
try fm.createDirectory(at: named, withIntermediateDirectories: true)
let info = named.appendingPathComponent("Info.plist")
let metadata = try PropertyListSerialization.data(fromPropertyList: [
    "CFBundleIdentifier": "com.bluepoch.m.reverse1999"], format: .binary, options: 0)
try metadata.write(to: info)
try check(PlayCover.discover(in: games) == ["com.bluepoch.m.reverse1999"], "display name")
try fm.moveItem(at: info, to: folder.appendingPathComponent("external"))
try fm.createSymbolicLink(at: info, withDestinationURL: folder.appendingPathComponent("external"))
try check(PlayCover.discover(in: games).isEmpty, "linked plist")
print("Workspace identity, PlayCover metadata and Maa connection tests passed.")
