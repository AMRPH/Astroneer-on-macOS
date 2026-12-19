import Foundation
import Testing
@testable import AstroneerBuilder

struct SteamSessionTests {
    private let start = "AppID 361420 adding PID 1352 as a tracked process \"Astro.exe\""
    private let stop = "Remove 361420 from running list"
    private let upload = "[AppID 361420] Starting sync (AC Exit)"

    @Test(arguments: [false, true])
    func installsRendererOnlyForAnInstalledGameWithoutConflictingMods(hasMod: Bool) throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: root) }
        let source = root.appendingPathComponent("dxmt/x64")
        let game = root.appendingPathComponent("steamapps/common/ASTRONEER")
        let exe = game.appendingPathComponent(GameLayout.shippingExecutable)
        let bin = exe.deletingLastPathComponent()
        let renderer = GameRenderer(source: source, game: game)
        let names = ["dxgi.dll", "d3d11.dll", "d3d10core.dll"]
        try fm.createDirectory(at: source, withIntermediateDirectories: true)
        for name in names {
            try Data(name.utf8).write(to: source.appendingPathComponent(name))
        }
        #expect(try renderer.installIfPresent() == false)
        #expect(!fm.fileExists(atPath: game.path))

        try fm.createDirectory(at: bin, withIntermediateDirectories: true)
        try Data().write(to: exe)
        let mod = bin.appendingPathComponent("d3d10core.dll")
        if hasMod { try Data("mod".utf8).write(to: mod) }
        #expect(try renderer.installIfPresent())
        #expect(try renderer.installIfPresent())
        if hasMod {
            #expect(try Data(contentsOf: mod) == Data("mod".utf8))
            #expect(!fm.fileExists(atPath: bin.appendingPathComponent("dxgi.dll").path))
            #expect(!fm.fileExists(atPath: bin.appendingPathComponent("d3d11.dll").path))
        } else {
            for name in names {
                #expect(try Data(contentsOf: bin.appendingPathComponent(name)) == Data(name.utf8))
            }
        }
    }

    @Test(arguments: ["Upload complete", "Failed sync"])
    func waitsForAstroneerCloudAfterExit(result: String) {
        var state = SteamActivity()
        state.record(start, now: 0)
        state.record(stop, now: 1)
        state.recordCloud(upload, now: 2)
        state.recordCloud("[AppID 3614200] Upload complete", now: 3)
        #expect(!state.shouldShutdown(at: 8))
        state.recordCloud("[AppID 361420] \(result)", now: 9)
        #expect(!state.shouldShutdown(at: 10.9))
        #expect(state.shouldShutdown(at: 11))
    }

    @Test func boundsCloudWaitWhenUploadStartsBeforeRemoval() {
        var state = SteamActivity()
        state.record(start, now: 0)
        state.recordCloud(upload, now: 1)
        state.record(stop, now: 2)
        #expect(!state.shouldShutdown(at: 91.9))
        #expect(state.shouldShutdown(at: 92))
    }

    @Test func cloudCompletionDuringRelaunchDoesNotCloseSteam() {
        var state = SteamActivity()
        state.record(start, now: 0)
        state.record(stop, now: 1)
        state.recordCloud(upload, now: 2)
        state.cancelShutdown()
        state.recordCloud("[AppID 361420] Upload complete", now: 3)
        #expect(!state.shouldShutdown(at: 6))
        state.record(start, now: 7)
        #expect(!state.shouldShutdown(at: 95))
        state.record(stop, now: 96)
        #expect(!state.shouldShutdown(at: 101.9))
        #expect(state.shouldShutdown(at: 102))
    }

    @Test func waitsForRemovalAndCancelsOnRestart() {
        var state = SteamActivity()
        state.record(start, now: 0)
        state.record("AppID 361420 no longer tracking PID 1352, exit code 0", now: 1)
        #expect(state.playing)
        #expect(!state.shouldShutdown(at: 10))
        state.record(stop, now: 11)
        #expect(!state.playing)
        #expect(!state.shouldShutdown(at: 16.9))
        state.record("AppID 361420 adding PID 1652 as a tracked process", now: 16.95)
        #expect(!state.shouldShutdown(at: 17))
        state.record(stop, now: 18)
        #expect(state.shouldShutdown(at: 24))
        state.cancelShutdown()
        #expect(!state.shouldShutdown(at: 25))
    }

    @Test func ignoresUnpairedStopsAndProtectsOtherGames() {
        var state = SteamActivity()
        state.record(stop, now: 0)
        #expect(!state.shouldShutdown(at: 10))
        state.record("AppID 3614200 adding PID 15 as a tracked process", now: 11)
        state.record(start, now: 12)
        state.record(stop, now: 13)
        #expect(!state.shouldShutdown(at: 20))
        state.record("Remove 3614200 from running list", now: 21)
        #expect(!state.shouldShutdown(at: 30))
    }

    @Test func followsNewCompleteRecordsAcrossCreationReplacementAndTruncation() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let stamp = "[2026-12-19 19:06:01] "
        var fresh = try SteamLog(url)
        try Data("\(stamp)\(start)\r\n\(stamp)\(stop)\r\n".utf8).write(to: url)
        #expect(try fresh.read() == [start, stop])
        var log = try SteamLog(url)
        #expect(try log.read().isEmpty)
        let file = try FileHandle(forWritingTo: url)
        defer { try? file.close() }
        try file.seekToEnd()
        try file.write(contentsOf: Data("\(stamp)\(start)".utf8))
        #expect(try log.read().isEmpty)
        try file.write(contentsOf: Data("\r\n".utf8))
        #expect(try log.read() == [start])
        try file.truncate(atOffset: 0)
        try file.seek(toOffset: 0)
        try file.write(contentsOf: Data("\(stamp)\(stop)\n".utf8))
        #expect(try log.read() == [stop])
        try file.truncate(atOffset: 0)
        try file.seek(toOffset: 0)
        try file.write(contentsOf: Data("\(stamp)\(start)\n".utf8))
        #expect(try log.read() == [start])
        try Data("\(stamp)\(stop)\n".utf8).write(to: url, options: .atomic)
        #expect(try log.read() == [stop])
        #expect(try log.read().isEmpty)
    }

    @Test func rejectsSteamOutsideThePrefix() {
        #expect(throws: BuilderFailure.self) {
            try SteamSession.run(arguments: ["/usr/bin/false", "/another/Steam/steam.exe", "-applaunch", "361420"])
        }
    }
}
