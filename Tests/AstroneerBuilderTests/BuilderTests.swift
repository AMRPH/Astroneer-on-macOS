import Foundation
import Testing
@testable import AstroneerBuilder

final class BuilderTests {
    private let temporary: URL

    init() throws {
        temporary = FileManager.default.temporaryDirectory
            .appendingPathComponent("astroneer-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: temporary)
    }

    @Test func testFindsPortableGameRootInsideArchiveFolder() throws {
        let root = temporary.appendingPathComponent("release/Astroneer", isDirectory: true)
        try makeGame(at: root)

        #expect(try GameLayout.locateRoot(in: temporary).path == root.path)
    }

    @Test func testRejectsIncompleteGameCopy() throws {
        try makeGame(at: temporary)
        try FileManager.default.removeItem(at: temporary.appendingPathComponent("Astro/Content/Paks/pakchunk0-WindowsNoEditor.pak"))
        #expect(throws: (any Error).self) { try GameLayout.locateRoot(in: temporary) }
    }

    @Test func testRejectsMissingWin64Binary() throws {
        try makeGame(at: temporary)
        try FileManager.default.removeItem(at: temporary.appendingPathComponent("Astro/Binaries/Win64/Astro-Win64-Shipping.exe"))
        #expect(throws: (any Error).self) { try GameLayout.locateRoot(in: temporary) }
    }

    @Test func testRejectsAmbiguousGameCopies() throws {
        try makeGame(at: temporary.appendingPathComponent("one", isDirectory: true))
        try makeGame(at: temporary.appendingPathComponent("two", isDirectory: true))

        #expect(throws: (any Error).self) { try GameLayout.locateRoot(in: temporary) }
    }

    @Test func testRejectsArchiveTraversalAndAbsolutePaths() throws {
        #expect(throws: (any Error).self) { try GameLayout.validateArchiveEntry("../escape/file") }
        #expect(throws: (any Error).self) { try GameLayout.validateArchiveEntry("folder\\..\\escape") }
        #expect(throws: (any Error).self) { try GameLayout.validateArchiveEntry("/tmp/escape") }
        #expect(throws: (any Error).self) { try GameLayout.validateArchiveEntry("C:\\escape") }
        try GameLayout.validateArchiveEntry("Astroneer/Astro.exe")
    }

    @Test func testSevenZipListingIgnoresArchiveHeaderButChecksEntries() throws {
        let safe = """
        Listing archive: /Users/me/Downloads/Astroneer.rar
        --
        Path = /Users/me/Downloads/Astroneer.rar
        Type = Rar
        ----------
        Path = Astroneer/Astro.exe
        """
        try GameLayout.validateSevenZipListing(safe)

        let unsafe = safe + "\nPath = ../escape\n"
        #expect(throws: (any Error).self) { try GameLayout.validateSevenZipListing(unsafe) }

        let encrypted = safe + "\nEncrypted = +\n"
        #expect(throws: (any Error).self) { try GameLayout.validateSevenZipListing(encrypted) }
    }

    @Test func testDetectsVersionWithoutGuessingUnrelatedNumbers() {
        #expect(GameLayout.detectedVersion(from: URL(fileURLWithPath: "/tmp/Astroneer.v1.0.rar")) == "1.0")
        #expect(GameLayout.detectedVersion(from: URL(fileURLWithPath: "/tmp/Astroneer.rar")) == nil)
        #expect(GameLayout.detectedVersion(from: URL(fileURLWithPath: "/tmp/ASTRONEER.v1.32.17.0.zip")) == "1.32.17.0")
    }

    @Test func testLauncherUsesForegroundD3D11AndPrivatePrefix() {
        let script = Launcher.script(for: .gameFiles(temporary))
        #expect(script.contains("-d3d11"))
        #expect(script.contains("SharedSupport/prefix"))
        #expect(script.contains("WINEDEBUG=-all"))
        #expect(script.contains("WINEDLLOVERRIDES=\"dxgi,d3d11,d3d10core=n,b;mscoree,mshtml=\""))
        #expect(script.contains("DXMT_LOG_LEVEL=none"))
        #expect(script.contains(#"C:\Astroneer\Astro.exe"#))
        #expect(!script.contains("NSBGOnly"))
        #expect(!script.contains("native,builtin"))
        #expect(!script.contains("steam.exe"))
    }

    @Test func testSteamLauncherUsesOfficialClientAndDoesNotHandleCredentials() {
        let script = Launcher.script(for: .steam)
        #expect(script.contains(LockedDependencies.steamInstaller.url.absoluteString))
        #expect(script.contains(LockedDependencies.steamInstaller.sha256))
        #expect(script.contains("steam://install/361420"))
        #expect(script.contains("-applaunch 361420"))
        #expect(script.contains("-d3d11"))
        #expect(script.contains("WINEDEBUG=-all"))
        #expect(script.contains("WINEDLLOVERRIDES=\"dxgi,d3d11,d3d10core=n,b;mscoree,mshtml=\""))
        #expect(script.contains("DXMT_LOG_LEVEL=none"))
        #expect(script.contains("steamapps/common/ASTRONEER/Astro.exe"))
        #expect(script.contains("MacOS/AstroneerSession"))
        #expect(script.contains("WINEMSYNC=1"))
        #expect(!script.contains("WINEESYNC="))
        #expect(!script.lowercased().contains("+password"))
        #expect(!script.contains("AstroEA"))
    }

    @Test func testSteamInstallAndPlayRoutes() throws {
        let contents = temporary.appendingPathComponent("App with spaces.app/Contents")
        let launcher = contents.appendingPathComponent("MacOS/launcher")
        let wine = contents.appendingPathComponent("SharedSupport/wswine/bin/wine")
        let steam = contents.appendingPathComponent("SharedSupport/prefix/drive_c/Program Files (x86)/Steam/steam.exe")
        let game = steam.deletingLastPathComponent().appendingPathComponent("steamapps/common/ASTRONEER/Astro.exe")
        for file in [launcher, wine, steam, game] {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        }
        try Data().write(to: steam)
        try "#!/bin/sh\nprintf '%s\\n' \"$@\"\n".write(to: wine, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: wine.path)
        let session = contents.appendingPathComponent("MacOS/AstroneerSession")
        try "#!/bin/sh\nif [ \"$1\" = --configure-cursor ]; then echo configured; exit 0; fi\nexec \"$@\"\n".write(to: session, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: session.path)
        let script = Launcher.script(for: .steam, preferredLanguage: "ru-RU").replacingOccurrences(of: "/usr/bin/osascript", with: "/usr/bin/true")
        try script.write(to: launcher, atomically: true, encoding: .utf8)
        let runner = ProcessRunner()
        let install = try runner.run("/bin/sh", [launcher.path]).output
        #expect(install.hasPrefix("configured\n"))
        #expect(install.hasSuffix("/Steam/steam.exe\n-language\nrussian\nsteam://install/361420\n"))
        try Data().write(to: game)
        let launch = try runner.run("/bin/sh", [launcher.path, "-windowed"]).output
        #expect(launch.hasPrefix("configured\n"))
        #expect(launch.hasSuffix("/Steam/steam.exe\n-language\nrussian\n-silent\n-applaunch\n361420\n-d3d11\n-culture=ru\n-windowed\n"))
    }

    @Test func captureIsLimitedToOneDisplayAndTheShippingExecutable() {
        let command = FullscreenCursor.registryArguments(displays: 1, disabled: false)
        #expect(command == [#"C:\windows\system32\reg.exe"#, "add",
                            #"HKCU\Software\Wine\AppDefaults\Astro-Win64-Shipping.exe\Mac Driver"#,
                            "/v", "CaptureDisplaysForFullscreen", "/t", "REG_SZ", "/d", "Y", "/f"])
        for count: UInt32 in [0, 2, 3] {
            #expect(FullscreenCursor.registryArguments(displays: count, disabled: false)[8] == "N")
        }
        #expect(FullscreenCursor.registryArguments(displays: 1, disabled: true)[8] == "N")
        let local = Launcher.script(for: .gameFiles(temporary))
        #expect(local.contains(#""$SESSION" --configure-cursor"#))
    }

    @Test func cursorConfigurationRejectsOtherPrefixes() {
        #expect(throws: BuilderFailure.self) { try FullscreenCursor.configure(in: temporary) }
    }

    @Test func respectsBuildLanguageAndKeepsSteamGPUEnabled() {
        let steam = Launcher.script(for: .steam, preferredLanguage: "en-US")
        #expect(!steam.contains("-language"))
        #expect(!steam.contains("-culture="))
        #expect(!steam.contains("-cef-disable-gpu"))
        #expect(steam.contains("DXVK_LOG_LEVEL=none"))
        #expect(Launcher.script(for: .gameFiles(temporary), preferredLanguage: "ru").contains("-d3d11 -culture=ru"))
    }

    @Test func defaultMetalFrameLimitCanBeOverridden() throws {
        for source in [BuildSource.steam, .gameFiles(temporary)] {
            let line = try #require(Launcher.script(for: source).split(separator: "\n").first { $0.hasPrefix("export DXMT_CONFIG=") })
            let command = "\(line)\nprintf '%s' \"$DXMT_CONFIG\""
            let runner = ProcessRunner()
            let defaults = try runner.run("/bin/sh", ["-c", command], environment: ["DXMT_CONFIG": ""])
            #expect(defaults.output == "d3d11.preferredMaxFrameRate=60;")
            let custom = "d3d11.preferredMaxFrameRate=0;"
            let override = try runner.run("/bin/sh", ["-c", command], environment: ["DXMT_CONFIG": custom])
            #expect(override.output == custom)
        }
    }

    @Test func testAppPlistRemovesRetinaFlagForWineMouseInput() throws {
        let app = temporary.appendingPathComponent("Astroneer.app", isDirectory: true)
        let contents = app.appendingPathComponent("Contents", isDirectory: true)
        let plistURL = contents.appendingPathComponent("Info.plist")
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
        let input: [String: Any] = ["NSHighResolutionCapable": true]
        try PropertyListSerialization.data(fromPropertyList: input, format: .xml, options: 0).write(to: plistURL)

        let options = BuildOptions(source: .gameFiles(temporary), outputDirectory: temporary, cacheDirectory: temporary)
        try AstroneerBuilder(options: options).configureInfoPlist(in: app, gameVersion: "1.0")

        let data = try Data(contentsOf: plistURL)
        let output = try #require(
            PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        )
        #expect(output["NSHighResolutionCapable"] == nil)
        #expect(output["DXMT"] as? Int == 1)
        #expect(output["DXVK"] as? Int == 0)
        #expect(output["Program Name and Path"] as? String == "/Astroneer/Astro.exe")
        #expect(output["CFBundleIconFile"] as? String == "Astroneer.icns")
        #expect(output["LSMinimumSystemVersion"] as? String == "15.0")
    }

    @Test func testSteamAppPlistTargetsSteam() throws {
        let app = temporary.appendingPathComponent("Astroneer.app", isDirectory: true)
        let contents = app.appendingPathComponent("Contents", isDirectory: true)
        let plistURL = contents.appendingPathComponent("Info.plist")
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
        try PropertyListSerialization.data(fromPropertyList: [:], format: .xml, options: 0).write(to: plistURL)

        let options = BuildOptions(source: .steam, outputDirectory: temporary, cacheDirectory: temporary)
        try AstroneerBuilder(options: options).configureInfoPlist(in: app, gameVersion: nil)

        let data = try Data(contentsOf: plistURL)
        let output = try #require(
            PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        )
        #expect(output["Program Name and Path"] as? String == "/Program Files (x86)/Steam/steam.exe")
        #expect(output["CFBundleIdentifier"] as? String == "local.AstroneerForMacOS.Steam")
        #expect(output["CFBundleIconFile"] as? String == "Astroneer.icns")
        #expect(output["CFBundleShortVersionString"] as? String == AstroneerBuilder.version)
    }

    @Test func testDependencyLockHasUniqueFilesAndSHA256Values() {
        #expect(Set(LockedDependencies.all.map(\.fileName)).count == LockedDependencies.all.count)
        for dependency in LockedDependencies.all {
            #expect(dependency.sha256.count == 64)
            #expect(dependency.sha256.range(of: "^[a-f0-9]{64}$", options: .regularExpression) != nil)
            #expect(dependency.url.scheme == "https")
        }
    }

    @Test func testProcessRunnerWorksWithoutCurrentDirectory() throws {
        let result = try ProcessRunner().run("/usr/bin/printf", ["ok"])
        #expect(result.output == "ok")
    }

    private func makeGame(at root: URL) throws {
        for path in ["Astro.exe", "Astro/Binaries/Win64/Astro-Win64-Shipping.exe", "Astro/Content/Paks/pakchunk0-WindowsNoEditor.pak"] {
            let file = root.appendingPathComponent(path)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: file)
        }
    }
}
