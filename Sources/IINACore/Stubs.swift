import Foundation

// Stub for Logger
enum Logger {
    enum Level: Int, Comparable {
        case verbose, debug, info, warning, error

        public static func < (a: Logger.Level, b: Logger.Level) -> Bool {
            return a.rawValue < b.rawValue
        }
    }
    struct Subsystem { }

    static var enabled = true
    static func makeSubsystem(_ name: String) -> Subsystem { return Subsystem() }
    static func log(_ message: @autoclosure () -> String, level: Level = .debug, subsystem: Subsystem? = nil) {
        #if DEBUG
        print("[\(level)] \(message())")
        #endif
    }
    static func fatal(_ message: String) {
        #if DEBUG
        print("[FATAL] \(message)")
        #endif
        // In a real app, this would crash. For the CLI, we'll just print.
    }
    static func ensure(_ condition: Bool, _ message: String) {
        if !condition {
            #if DEBUG
            print("[ENSURE FAILED] \(message)")
            #endif
        }
    }
}

// Stub for Preferences
enum PK: String {
    case enableInitialVolume, initialVolume, softVolume, enableAdvancedSettings, useMpvOsd, logFile, screenshotFolder, screenshotSaveToFile, screenshotTemplate, screenshotFormat, screenshotSw, inputMediaKeys, keepOpenOnFileEnd, playlistAutoPlayNext, resumeLastPosition, initialWindowSizePosition, videoThreads, audioThreads, hardwareDecoder, audioLanguage, maxVolume, spdifAC3, spdifDTS, spdifDTSHD, audioDevice, replayGain, replayGainPreamp, replayGainClip, replayGainFallback, subAuto, defaultEncoding, subOverrideLevel, secondarySubOverrideLevel, subTextFont, subTextSize, subTextColorString, subBgColorString, subBold, subItalic, subBlur, subSpacing, subBorderSize, subBorderColorString, subShadowSize, subShadowColorString, subAlignX, subAlignY, subMarginX, subMarginY, subPos, subLang, displayInLetterBox, subScaleWithWindow, enableCache, defaultCacheSize, secPrefech, userAgent, transportRTSPThrough, ytdlEnabled, ytdlRawOptions, audioDriverEnableAVFoundation, useUserDefinedConfDir, userDefinedConfDir, userOptions
}

struct Preference {
    // Return hardcoded default values
    static func bool(for key: PK) -> Bool {
        switch key {
        case .enableInitialVolume: return false
        case .useMpvOsd: return false
        case .enableAdvancedSettings: return false
        default: return true
        }
    }
    static func integer(for key: PK) -> Int {
        switch key {
        case .initialVolume: return 100
        case .softVolume: return 100
        default: return 0
        }
    }
    static func string(for key: PK) -> String? { return nil }
    static func float(for key: PK) -> Float { return 0.0 }
    static func double(for key: PK) -> Double { return 0.0 }

    static func `enum`<T: RawRepresentable>(for key: PK) -> T where T.RawValue == Int {
        fatalError("Not implemented")
    }
}

// Stub for Utility
struct Utility {
    static var watchLaterURL = URL(fileURLWithPath: "/tmp/iina-watch-later")
    static var screenshotCacheURL = URL(fileURLWithPath: "/tmp/iina-screenshots")
    static var exeDirURL = URL(fileURLWithPath: "/tmp")
    static func showAlert(_: String, arguments: [Any] = [], disableMenus: Bool = false) {
        print("ALERT: \(arguments)")
    }
    static func getFilePath(Configs: [String:String], forConfig: String, showAlert: Bool) -> String? { return nil }
}

// Stub for MPVOptionDefaults
struct MPVOptionDefaults {
    static let shared = MPVOptionDefaults()
    func getDouble(_ name: String) -> Double? { return nil }
    func getInt(_ name: String) -> Int? { return nil }
    func getString(_ name: String) -> String? { return nil }
}

// Stub for JavascriptPlugin
struct JavascriptPlugin {
    static var hasYTDL = false
}

// Stub for HardwareDecodeCapabilities
struct HardwareDecodeCapabilities {
    static let shared = HardwareDecodeCapabilities()
    func isSupported(_ type: Any) -> Bool { return false }
}

// Stub for KeyBinding related things
struct PrefKeyBindingViewController {
    static var userConfigs: [String: String] = [:]
    static var defaultConfigs: [String: String] = [:]
}

// Stub for ObjcUtils
struct ObjcUtils {
    static func silenced(block: () -> Void) { block() }
}

// Global function stub
func mutableRawPointerOf<T: AnyObject>(obj: T) -> UnsafeMutableRawPointer {
    return Unmanaged.passUnretained(obj).toOpaque()
}

func bridge<T: AnyObject>(ptr: UnsafeMutableRawPointer) -> T {
    return Unmanaged<T>.fromOpaque(ptr).takeUnretainedValue()
}

// Dummy MPVFilter struct
struct MPVFilter {
    var stringFormat: String = ""
}
protocol MPVOptionValue {
    static var defaultValue: Self { get }
    init?(rawValue: String)
}

// Dummy EventController
class EventController {
    struct Name: RawRepresentable, Equatable, Hashable {
        var rawValue: String
    }
    func emit(_ name: Name, data: Any? = nil) {}
    func hasListener(for name: Name) -> Bool { return false }
}

// Stubs for PlaybackInfo dependencies
enum PlayerState {
    case idle, starting, loading, paused, playing, stopping, shuttingDown, shutDown
    var active: Bool {
        switch self {
        case .idle, .shuttingDown, .shutDown:
            return false
        default:
            return true
        }
    }
     var loaded: Bool {
        switch self {
        case .paused, .playing:
            return true
        default:
            return false
        }
    }
}

struct SleepPreventer {
    static func updateSleepPrevention() {}
}

class NowPlayingInfoManager {
    static let shared = NowPlayingInfoManager()
    func updateInfo(withTitle: Bool = false) {}
}

struct MPVPlaylistItem: Hashable {
    var filename: String
    var isPlaying: Bool = false
}

struct MPVChapter {}
struct FFThumbnail {}
struct FileInfo {}


// Dummy MPVNode
struct MPVNode {
    static func parse(_ node: Any) throws -> Any? { return nil }
    static func create(_ value: Any) throws -> Any? { return nil }
    static func free(_ node: Any) {}
}
