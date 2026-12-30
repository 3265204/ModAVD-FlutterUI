import Darwin
import Foundation

/// Stable across unrelated atomic rewrites. A new slot occupant, SDK, endpoint
/// or ADB binary invalidates an exported connection. No shell or plutil calls.
struct MaaBinding: Codable, Equatable {
    let path, id, created, serial, address, adb: String
    let slot, base, managerPort, port: Int
    let sdk, adbStamp: String
    let configuredBase, configuredManager, configuredScript: Int?

    init(_ files: WorkspaceFiles, request: Object) throws {
        guard let index = request["slot"] as? Int, (0...9).contains(index), index != 5,
              let first = request["port_base"] as? Int,
              let privatePort = request["adb_server_port"] as? Int,
              let scriptPort = request["script_adb_server_port"] as? Int,
              [first, privatePort, scriptPort].allSatisfy({ (1024...65535).contains($0) && $0 != 5037 }),
              scriptPort != privatePort, first + index * 10 < 65535,
              files.config["shareDefaultAdbServer"] as? Bool != true else { throw BridgeFailure.ports }
        let console = first + index * 10
        let expectedSerial = "emulator-\(console)"
        let expectedAddress = "127.0.0.1:\(console + 1)"
        guard let requested = request["path"] as? String,
              let (canonical, owner) = try? WorkspaceFiles.checkedRoot(requested),
              owner == files.id, canonical.path == files.root.path, request["id"] as? String == owner,
              let birth = files.births[String(index)], request["created"] as? String == birth,
              request["serial"] as? String == expectedSerial, request["address"] as? String == expectedAddress
        else { throw BridgeFailure.stale }

        func configured(_ key: String, _ expected: Int) throws -> Int? {
            guard let field = files.config[key] else { return nil }
            guard let value = field as? Int, value == expected else { throw BridgeFailure.ports }
            return value
        }
        configuredBase = try configured("portBase", first)
        configuredManager = try configured("adbServerPort", privatePort)
        configuredScript = try configured("scriptAdbServerPort", scriptPort)
        guard let sdkRoot = (files.config["sdkRoot"] ?? "") as? String else {
            throw BridgeFailure.stale
        }
        let name = sdkRoot.trimmingCharacters(in: .whitespacesAndNewlines)
        let directory = URL(fileURLWithPath: name.isEmpty ? "sdk" : name,
                            isDirectory: true, relativeTo: files.root)
        guard let actual = request["adb_exe"] as? String, actual.hasPrefix("/"),
              let binary = try? canonicalNode(directory.appendingPathComponent("platform-tools/adb")),
              let declared = try? canonicalNode(URL(fileURLWithPath: actual)),
              binary.path == declared.path,
              let info = try? attributes(binary), info.st_mode & 0o111 != 0,
              info.st_mode & 0o022 == 0 else { throw BridgeFailure.stale }
        path = files.root.path
        id = files.id
        slot = index
        created = birth
        serial = expectedSerial
        address = expectedAddress
        base = first
        managerPort = privatePort
        port = scriptPort
        sdk = sdkRoot
        adb = binary.path
        adbStamp = stamp(info)
    }

    func validate() throws {
        let current = try MaaBinding(WorkspaceFiles(path), request: [
            "path": path, "id": id, "created": created, "serial": serial, "address": address,
            "slot": slot, "port_base": base, "adb_server_port": managerPort,
            "script_adb_server_port": port, "adb_exe": adb,
        ])
        guard current == self else { throw BridgeFailure.stale }
    }

    var prefix: [String] { ["-H", "127.0.0.1", "-P", String(port), "-s", serial] }
    var environment: [String: String] {
        ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin", "HOME": NSHomeDirectory(),
         "ADB_LOCAL_TRANSPORT_MAX_PORT": "5554"]
    }

    func read(_ args: [String]) throws -> String {
        let process = Process(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: adb)
        process.arguments = prefix + args
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.standardOutput = output
        let done = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in done.signal() }
        try process.run()
        // Drain while the child runs. Bound both memory and time even when
        // a child fills a pipe, or a descendant inherits its write end.
        let input = output.fileHandleForReading
        defer {
            try? input.close()
            if process.isRunning {
                process.terminate()
                if done.wait(timeout: .now() + .milliseconds(200)) == .timedOut && process.isRunning {
                    kill(process.processIdentifier, SIGKILL)
                    _ = done.wait(timeout: .now() + 1)
                }
            }
        }
        let deadline = DispatchTime.now() + 5
        var fd = pollfd(fd: input.fileDescriptor, events: Int16(POLLIN), revents: 0)
        var bytes = Data()
        var buffer = [UInt8](repeating: 0, count: 8192)
        while true {
            let now = DispatchTime.now()
            guard now < deadline else { throw BridgeFailure.export }
            let remaining = (deadline.uptimeNanoseconds - now.uptimeNanoseconds) / 1_000_000
            let ready = poll(&fd, 1, Int32(max(1, remaining)))
            if ready < 0 && errno == EINTR { continue }
            guard ready > 0, fd.revents & Int16(POLLIN | POLLHUP) != 0 else { throw BridgeFailure.export }
            let count = Darwin.read(fd.fd, &buffer, buffer.count)
            if count < 0 && errno == EINTR { continue }
            guard count >= 0, bytes.count + count < 65536 else { throw BridgeFailure.export }
            if count == 0 { break }
            bytes.append(contentsOf: buffer.prefix(count))
        }
        guard done.wait(timeout: deadline) == .success, process.terminationStatus == 0,
              !bytes.isEmpty, let text = String(data: bytes, encoding: .utf8)
        else { throw BridgeFailure.export }
        return text
    }

    func checkDevice() throws {
        guard try read(["get-state"]) == "device\n" else { throw BridgeFailure.export }
    }
}
