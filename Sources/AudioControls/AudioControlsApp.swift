import CoreAudio
import SwiftUI

@main
struct AudioControlsApp: App {
    @StateObject private var audioManager = AudioDeviceManager()

    var body: some Scene {
        WindowGroup {
            ContentView(audioManager: audioManager)
                .frame(minWidth: 520, minHeight: 420)
        }
    }
}

@MainActor
final class AudioDeviceManager: ObservableObject {
    @Published private(set) var inputDevices: [AudioDevice] = []
    @Published private(set) var outputDevices: [AudioDevice] = []
    @Published private(set) var defaultInputID: AudioDeviceID?
    @Published private(set) var defaultOutputID: AudioDeviceID?
    @Published var errorMessage: String?

    init() {
        refresh()
    }

    func refresh() {
        do {
            let deviceIDs = try Self.readDeviceIDs()
            let devices = try deviceIDs.map(Self.makeDevice)
            inputDevices = devices.filter(\.hasInput)
            outputDevices = devices.filter(\.hasOutput)
            defaultInputID = try Self.readDefaultDevice(selector: kAudioHardwarePropertyDefaultInputDevice)
            defaultOutputID = try Self.readDefaultDevice(selector: kAudioHardwarePropertyDefaultOutputDevice)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func selectDefault(_ device: AudioDevice, for direction: AudioDirection) {
        do {
            let selector = direction == .input
                ? kAudioHardwarePropertyDefaultInputDevice
                : kAudioHardwarePropertyDefaultOutputDevice
            var address = Self.address(selector, scope: kAudioObjectPropertyScopeGlobal)
            var deviceID = device.id
            let status = AudioObjectSetPropertyData(
                AudioObjectID(kAudioObjectSystemObject),
                &address,
                0,
                nil,
                UInt32(MemoryLayout<AudioDeviceID>.size),
                &deviceID
            )
            guard status == noErr else { throw AudioCoreError(status: status) }
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func volume(for device: AudioDevice, direction: AudioDirection) -> Float? {
        let scope = direction == .input
            ? kAudioObjectPropertyScopeInput
            : kAudioObjectPropertyScopeOutput
        var address = Self.address(kAudioDevicePropertyVolumeScalar, scope: scope)
        guard AudioObjectHasProperty(device.id, &address) else { return nil }

        var volume: Float = 0
        var size = UInt32(MemoryLayout<Float>.size)
        let status = AudioObjectGetPropertyData(device.id, &address, 0, nil, &size, &volume)
        return status == noErr ? volume : nil
    }

    func setVolume(_ volume: Float, for device: AudioDevice, direction: AudioDirection) {
        let scope = direction == .input
            ? kAudioObjectPropertyScopeInput
            : kAudioObjectPropertyScopeOutput
        var address = Self.address(kAudioDevicePropertyVolumeScalar, scope: scope)
        var value = volume
        let status = AudioObjectSetPropertyData(
            device.id,
            &address,
            0,
            nil,
            UInt32(MemoryLayout<Float>.size),
            &value
        )
        if status != noErr {
            errorMessage = AudioCoreError(status: status).localizedDescription
        }
    }

    private static func readDeviceIDs() throws -> [AudioDeviceID] {
        var address = address(kAudioHardwarePropertyDevices, scope: kAudioObjectPropertyScopeGlobal)
        var size: UInt32 = 0
        var status = AudioObjectGetPropertyDataSize(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size
        )
        guard status == noErr else { throw AudioCoreError(status: status) }

        let count = Int(size) / MemoryLayout<AudioDeviceID>.size
        var devices = [AudioDeviceID](repeating: AudioObjectID(kAudioObjectUnknown), count: count)
        status = devices.withUnsafeMutableBufferPointer { buffer in
            AudioObjectGetPropertyData(
                AudioObjectID(kAudioObjectSystemObject),
                &address,
                0,
                nil,
                &size,
                buffer.baseAddress!
            )
        }
        guard status == noErr else { throw AudioCoreError(status: status) }
        return devices
    }

    private static func makeDevice(_ id: AudioDeviceID) throws -> AudioDevice {
        var nameAddress = address(kAudioObjectPropertyName, scope: kAudioObjectPropertyScopeGlobal)
        var unmanagedName: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = AudioObjectGetPropertyData(id, &nameAddress, 0, nil, &size, &unmanagedName)
        guard status == noErr else { throw AudioCoreError(status: status) }
        guard let name = unmanagedName?.takeUnretainedValue() else {
            throw AudioCoreError(status: kAudioHardwareBadPropertySizeError)
        }

        var inputAddress = address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeInput)
        var outputAddress = address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeOutput)
        return AudioDevice(
            id: id,
            name: name as String,
            hasInput: AudioObjectHasProperty(id, &inputAddress),
            hasOutput: AudioObjectHasProperty(id, &outputAddress)
        )
    }

    private static func readDefaultDevice(selector: AudioObjectPropertySelector) throws -> AudioDeviceID? {
        var address = address(selector, scope: kAudioObjectPropertyScopeGlobal)
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )
        guard status == noErr else { throw AudioCoreError(status: status) }
        return deviceID == kAudioObjectUnknown ? nil : deviceID
    }

    private static func address(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
    }
}

struct AudioDevice: Identifiable {
    let id: AudioDeviceID
    let name: String
    let hasInput: Bool
    let hasOutput: Bool
}

enum AudioDirection {
    case input
    case output
}

private struct AudioCoreError: LocalizedError {
    let status: OSStatus

    var errorDescription: String? {
        "Core Audio returned error \(status)."
    }
}

