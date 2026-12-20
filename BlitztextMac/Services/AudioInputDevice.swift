import CoreAudio
import Foundation
import IOKit

/// Ein Mikrofon, wie macOS es meldet.
struct AudioInputDevice: Identifiable, Equatable {
    enum Kind { case builtIn, iPhone, virtual, other }

    let id: String
    let name: String
    let kind: Kind

    /// Kurzer Name für die Pille.
    var shortName: String {
        switch kind {
        case .builtIn: return "MacBook"
        case .iPhone: return "iPhone"
        case .virtual, .other: return name
        }
    }
}

/// Welches Mikrofon Blitztext bei offenem und bei geschlossenem Deckel nimmt.
/// Gespeichert wird eine der Konstanten oder die feste Kennung eines Geräts.
struct MicrophoneSelection: Codable, Equatable {
    static let builtIn = "builtIn"
    static let iPhone = "iPhone"
    static let system = "system"

    var lidOpen = MicrophoneSelection.builtIn
    var lidClosed = MicrophoneSelection.iPhone

    /// Mikrofone in der Reihenfolge, in der sie versucht werden.
    /// Bei geschlossenem Deckel fehlt das interne Mikrofon: macOS meldet es weiter als aktiv,
    /// es ist dann aber abgeschaltet.
    func candidates(
        devices: [AudioInputDevice],
        systemDefaultID: String?,
        isLidClosed: Bool
    ) -> [AudioInputDevice] {
        let usable = devices.filter { !(isLidClosed && $0.kind == .builtIn) }
        let choice = isLidClosed ? lidClosed : lidOpen

        func matches(_ device: AudioInputDevice) -> Bool {
            switch choice {
            case Self.builtIn: return device.kind == .builtIn
            case Self.iPhone: return device.kind == .iPhone
            case Self.system: return device.id == systemDefaultID
            default: return device.id == choice
            }
        }

        let ordered = usable.filter(matches)
            + usable.filter { $0.id == systemDefaultID }
            + usable.filter { $0.kind == .builtIn }
            + usable.filter { $0.kind == .other }
            + usable.filter { $0.kind == .iPhone }

        var seen = Set<String>()
        return ordered.filter { seen.insert($0.id).inserted }
    }

    func currentCandidates() -> [AudioInputDevice] {
        candidates(
            devices: AudioInputDevices.all(),
            systemDefaultID: AudioInputDevices.systemDefaultID,
            isLidClosed: LidState.isClosed
        )
    }
}

enum LidState {
    /// Macs ohne Deckel melden nichts und gelten als offen.
    static var isClosed: Bool {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard service != 0 else { return false }
        defer { IOObjectRelease(service) }
        let value = IORegistryEntryCreateCFProperty(
            service, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0
        )
        return value?.takeRetainedValue() as? Bool ?? false
    }
}

enum AudioInputDevices {
    static func all() -> [AudioInputDevice] {
        var address = globalAddress(kAudioHardwarePropertyDevices)
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr else { return [] }

        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else { return [] }

        return ids.compactMap { id in
            guard hasInput(id),
                  let uid = string(id, kAudioDevicePropertyDeviceUID),
                  let name = string(id, kAudioObjectPropertyName) else { return nil }
            return AudioInputDevice(id: uid, name: name, kind: kind(id))
        }
    }

    static var systemDefaultID: String? {
        uint32(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyDefaultInputDevice)
            .flatMap { string($0, kAudioDevicePropertyDeviceUID) }
    }

    private static func kind(_ id: AudioObjectID) -> AudioInputDevice.Kind {
        switch uint32(id, kAudioDevicePropertyTransportType) {
        case kAudioDeviceTransportTypeBuiltIn: return .builtIn
        case kAudioDeviceTransportTypeContinuityCaptureWired,
             kAudioDeviceTransportTypeContinuityCaptureWireless: return .iPhone
        case kAudioDeviceTransportTypeVirtual, kAudioDeviceTransportTypeAggregate: return .virtual
        default: return .other
        }
    }

    private static func hasInput(_ id: AudioObjectID) -> Bool {
        var address = globalAddress(kAudioDevicePropertyStreams)
        address.mScope = kAudioObjectPropertyScopeInput
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr && size > 0
    }

    private static func globalAddress(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
    }

    private static func uint32(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> UInt32? {
        var address = globalAddress(selector)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }

    private static func string(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = globalAddress(selector)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }
}
