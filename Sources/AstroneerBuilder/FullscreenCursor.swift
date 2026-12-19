import CoreGraphics
import Foundation

/// Wine captures *all* displays when this option is enabled. Restrict it
/// to the game executable, and opt out when a second screen is online.
public enum FullscreenCursor {
    static let key = #"HKCU\Software\Wine\AppDefaults\Astro-Win64-Shipping.exe\Mac Driver"#
    static let name = "CaptureDisplaysForFullscreen"

    static func registryArguments(displays: UInt32, disabled: Bool) -> [String] {
        let value = displays == 1 && !disabled ? "Y" : "N"
        return [#"C:\windows\system32\reg.exe"#, "add", key, "/v", name, "/t", "REG_SZ", "/d", value, "/f"]
    }

    public static func configure(in contents: URL) throws {
        let support = contents.appendingPathComponent("SharedSupport")
        let env = ProcessInfo.processInfo.environment
        guard env["WINEPREFIX"] == support.appendingPathComponent("prefix").path else {
            throw BuilderFailure.message("Expected the bundled Wine prefix.")
        }
        var count: UInt32 = 0
        if CGGetOnlineDisplayList(0, nil, &count) != .success { count = 0 }
        let process = Process()
        process.executableURL = support.appendingPathComponent("wswine/bin/wine")
        process.arguments = registryArguments(displays: count, disabled: env["ASTRONEER_CAPTURE"] == "0")
        process.currentDirectoryURL = support.appendingPathComponent("prefix/drive_c/windows/system32")
        process.standardOutput = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw BuilderFailure.message("Could not configure fullscreen cursor capture for Astroneer.")
        }
    }
}
