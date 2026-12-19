import Darwin
import Foundation

/// Steam renders its interface with DXVK. Only the Unreal process needs DXMT.
struct GameRenderer {
    static let libraries = ["dxgi.dll", "d3d11.dll", "d3d10core.dll"]
    let source: URL
    let game: URL

    func installIfPresent() throws -> Bool {
        let exe = game.appendingPathComponent(GameLayout.shippingExecutable)
        let fm = FileManager.default
        guard fm.fileExists(atPath: exe.path) else { return false }
        let destination = exe.deletingLastPathComponent()
        // A preexisting renderer or mod must never be partially replaced.
        for name in Self.libraries {
            let target = destination.appendingPathComponent(name)
            let file = source.appendingPathComponent(name)
            guard fm.fileExists(atPath: file.path) else { return true }
            if fm.fileExists(atPath: target.path), !fm.contentsEqual(atPath: file.path, andPath: target.path) {
                return true
            }
        }
        for name in Self.libraries {
            let target = destination.appendingPathComponent(name)
            if !fm.fileExists(atPath: target.path) {
                try fm.copyItem(at: source.appendingPathComponent(name), to: target)
            }
        }
        return true
    }
}

public enum SteamSession {
    public static func run(arguments: [String]) throws -> Int32 {
        guard let prefix = ProcessInfo.processInfo.environment["WINEPREFIX"],
              prefix.hasPrefix("/"), arguments.count >= 3, arguments[0].hasPrefix("/"),
              arguments[1] == prefix + "/drive_c/Program Files (x86)/Steam/steam.exe" else {
            throw BuilderFailure.message("Expected the bundled Steam client and Wine prefix.")
        }
        let wine = URL(fileURLWithPath: arguments[0])
        let steam = URL(fileURLWithPath: arguments[1])
        let logs = steam.deletingLastPathComponent().appendingPathComponent("logs")
        let server = wine.deletingLastPathComponent().appendingPathComponent("wineserver")

        func launch(_ executable: URL, _ args: [String]) throws -> Process {
            let process = Process()
            process.executableURL = executable
            process.arguments = args
            try process.run()
            return process
        }

        let lock = open(prefix + "/.astroneer-session", O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard lock >= 0 else { throw POSIXError(.EACCES) }
        defer { close(lock) }
        // A second launch can forward the play command after installation. The
        // original monitor owns the log cursors and cancels any pending shutdown.
        enum Signal: UInt8 { case idle, playing, relaunch }
        func readSignal() -> Signal? {
            var value: UInt8 = 0
            return pread(lock, &value, 1, 0) == 1 ? Signal(rawValue: value) : nil
        }
        func signal(_ state: Signal) {
            var value = state.rawValue
            _ = pwrite(lock, &value, 1, 0)
        }
        if flock(lock, LOCK_EX | LOCK_NB) != 0 {
            guard errno == EWOULDBLOCK else { throw POSIXError(.EIO) }
            if readSignal() != .playing {
                signal(.relaunch)
                _ = try launch(wine, Array(arguments.dropFirst()))
            }
            return 0
        }
        signal(.idle)
        var gameLog = try SteamLog(logs.appendingPathComponent("gameprocess_log.txt"))
        var clientLog = try SteamLog(logs.appendingPathComponent("bootstrap_log.txt"))
        var cloudLog = try SteamLog(logs.appendingPathComponent("cloud_log.txt"))
        let renderer = GameRenderer(
            source: URL(fileURLWithPath: prefix).deletingLastPathComponent().appendingPathComponent("dxmt/x64"),
            game: steam.deletingLastPathComponent().appendingPathComponent("steamapps/common/ASTRONEER")
        )
        var configured = try renderer.installIfPresent()
        var activity = SteamActivity()
        let client = try launch(wine, Array(arguments.dropFirst()))
        var waiter: Process?
        // This is only our "wineserver -w" wait process, never the running server.
        defer { if let waiter, waiter.isRunning { waiter.terminate() } }
        var shutdown: Process?
        var exitDeadline: TimeInterval?
        while true {
            let now = ProcessInfo.processInfo.systemUptime
            for entry in try clientLog.read() {
                if entry == "Shutdown", exitDeadline == nil { exitDeadline = now + 20 }
                if entry.hasPrefix("Startup - updater built"), exitDeadline != nil, shutdown == nil {
                    // Steam updates shut down the bootstrapper and launch another client.
                    exitDeadline = nil
                    activity = SteamActivity()
                }
            }
            if let exitDeadline, now >= exitDeadline { return 0 }
            if !client.isRunning {
                let status = client.terminationStatus
                guard status == 0 || status == 42 else { return status }
                // Exit 42 hands control to another steam.exe inside this prefix.
                if waiter == nil { waiter = try launch(server, ["-w"]) }
                if waiter?.isRunning == false { return 0 }
            }
            for entry in try gameLog.read() { activity.record(entry, now: now) }
            for entry in try cloudLog.read() { activity.recordCloud(entry, now: now) }
            if !configured && !activity.playing { configured = try renderer.installIfPresent() }
            let previous = readSignal()
            if previous == .relaunch { activity.cancelShutdown() }
            let current: Signal = activity.playing ? .playing : .idle
            if previous != current { signal(current) }
            if exitDeadline == nil, shutdown == nil, activity.shouldShutdown(at: now) {
                shutdown = try launch(wine, [steam.path, "-shutdown"])
                exitDeadline = now + 20
            }
            Thread.sleep(forTimeInterval: 0.5)
        }
    }
}

struct SteamActivity {
    private var running = Set<String>()
    private var shutdownAt: TimeInterval?
    private var uploading = false
    var playing: Bool { running.contains("361420") }

    mutating func record(_ entry: String, now: TimeInterval) {
        if let match = entry.prefixMatch(of: /AppID ([0-9]+) adding PID [0-9]+ as a tracked process(?: |$)/) {
            running.insert(String(match.1))
            shutdownAt = nil
        } else if let match = entry.wholeMatch(of: /Remove ([0-9]+) from running list/),
                  running.remove(String(match.1)) == "361420", running.isEmpty {
            shutdownAt = now + (uploading ? 90 : 6)
        }
    }

    mutating func recordCloud(_ entry: String, now: TimeInterval) {
        guard entry.hasPrefix("[AppID 361420]") else { return }
        if entry.contains("Starting sync"), entry.contains("AC Exit") {
            uploading = true
            if shutdownAt != nil { shutdownAt = now + 90 }
        } else if uploading, entry.contains("Upload complete") || entry.contains("Failed sync") {
            uploading = false
            if shutdownAt != nil { shutdownAt = now + 2 }
        }
    }

    mutating func cancelShutdown() { shutdownAt = nil }
    func shouldShutdown(at time: TimeInterval) -> Bool {
        guard let shutdownAt else { return false }
        return time >= shutdownAt && running.isEmpty
    }
}

/// Tail complete, timestamped Steam records. Check a short suffix at the
/// cursor so truncate-and-rewrite is detected even if the file grew again.
struct SteamLog {
    private let file: URL
    private var inode: ino_t = 0
    private var offset: UInt64 = 0
    private var modified = timespec()
    private var marker = Data()
    private var partial = Data()

    init(_ url: URL) throws {
        file = url
        _ = try read(skipExisting: true)
    }

    mutating func read(skipExisting: Bool = false) throws -> [String] {
        var info = stat()
        guard lstat(file.path, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { return [] }
        let size = UInt64(info.st_size)
        if inode == info.st_ino, offset == size,
           modified.tv_sec == info.st_mtimespec.tv_sec, modified.tv_nsec == info.st_mtimespec.tv_nsec {
            return []
        }
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        if skipExisting {
            offset = size
        } else if inode != info.st_ino || size < offset {
            offset = 0
        } else if !marker.isEmpty {
            try handle.seek(toOffset: offset - UInt64(marker.count))
            if try handle.read(upToCount: marker.count) ?? Data() != marker { offset = 0 }
        }
        if offset == 0 { partial.removeAll() }
        if size > offset {
            try handle.seek(toOffset: offset)
            partial.append(try handle.read(upToCount: Int(size - offset)) ?? Data())
        }
        let count = min(size, 64)
        try handle.seek(toOffset: size - count)
        marker = count == 0 ? Data() : try handle.read(upToCount: Int(count)) ?? Data()
        inode = info.st_ino
        offset = size
        modified = info.st_mtimespec
        var entries: [String] = []
        while let end = partial.firstIndex(of: 10) {
            let line = String(decoding: partial[..<end], as: UTF8.self)
            partial.removeSubrange(...end)
            guard line.first == "[", let stamp = line.range(of: "] ") else { continue }
            entries.append(String(line[stamp.upperBound...]).trimmingCharacters(in: .newlines))
        }
        return entries
    }
}
