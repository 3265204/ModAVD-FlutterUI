import Darwin
import Foundation

// Drop inherited transport overrides. For screen capture, input, and file
// transfers, replace this process with ADB and leave all three streams intact.
func forward(_ binding: MaaBinding, _ args: [String]) throws -> Never {
    let allowed = ["get-state", "get-serialno", "shell", "exec-out", "push", "pull", "wait-for-device"]
    guard args.count >= 3, args[0] == "-s", args[1] == binding.serial,
          allowed.contains(args[2]) else { throw BridgeFailure.invalid }
    var argv = ([binding.adb] + binding.prefix + args.dropFirst(2)).map { strdup($0) } + [nil]
    var env = binding.environment.map { strdup("\($0.key)=\($0.value)") } + [nil]
    execve(binding.adb, &argv, &env)
    throw BridgeFailure.export
}

do {
    guard let executable = Bundle.main.executableURL else { throw BridgeFailure.invalid }
    let folder = executable.deletingLastPathComponent()
    let info = try attributes(folder, directory: true)
    guard info.st_uid == geteuid(), info.st_mode & 0o777 == 0o700 else { throw BridgeFailure.invalid }
    let data = try readRegular(folder.appendingPathComponent("connection.json"), limit: 16384, privateFile: true)
    let binding = try JSONDecoder().decode(MaaBinding.self, from: data)
    try binding.validate()
    let args = Array(CommandLine.arguments.dropFirst())
    switch args {
    case ["version"], ["--version"]:
        print(try binding.read(["version"]), terminator: "")
    case ["devices"], ["devices", "-l"]:
        let lines = try binding.read(args).split(separator: "\n")
        guard lines.first == "List of devices attached" else { throw BridgeFailure.invalid }
        print("List of devices attached")
        for line in lines.dropFirst() where line.split(whereSeparator: \.isWhitespace).first.map(String.init) == binding.serial {
            print(line)
        }
        print("")
    case ["connect", binding.serial]:
        try binding.checkDevice()
        print("already connected to \(binding.serial)")
    default:
        try forward(binding, args)
    }
} catch {
    fputs("ModAVD: check the running instance and re-export its Maa connection.\n", stderr)
    exit(2)
}
