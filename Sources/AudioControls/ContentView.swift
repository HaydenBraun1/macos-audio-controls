import CoreAudio
import SwiftUI

struct ContentView: View {
    @ObservedObject var audioManager: AudioDeviceManager

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Audio Controls")
                        .font(.largeTitle.bold())
                    Text("Manage audio devices connected to this Mac")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Refresh", systemImage: "arrow.clockwise") {
                    audioManager.refresh()
                }
            }

            if let error = audioManager.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
            }

            List {
                deviceSection(
                    title: "Output",
                    devices: audioManager.outputDevices,
                    direction: .output,
                    defaultID: audioManager.defaultOutputID
                )
                deviceSection(
                    title: "Input",
                    devices: audioManager.inputDevices,
                    direction: .input,
                    defaultID: audioManager.defaultInputID
                )
            }
            .listStyle(.inset)
        }
        .padding(20)
    }

    @ViewBuilder
    private func deviceSection(
        title: String,
        devices: [AudioDevice],
        direction: AudioDirection,
        defaultID: AudioDeviceID?
    ) -> some View {
        Section(title) {
            if devices.isEmpty {
                Text("No \(title.lowercased()) devices found.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(devices) { device in
                    DeviceRow(
                        device: device,
                        direction: direction,
                        isDefault: device.id == defaultID,
                        audioManager: audioManager
                    )
                }
            }
        }
    }
}

private struct DeviceRow: View {
    let device: AudioDevice
    let direction: AudioDirection
    let isDefault: Bool
    @ObservedObject var audioManager: AudioDeviceManager
    @State private var volume: Float?

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: direction == .output ? "speaker.wave.2" : "mic")
                .frame(width: 24)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(device.name)
                        .fontWeight(.medium)
                    if isDefault {
                        Text("Default")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if let volume {
                    HStack {
                        Slider(
                            value: Binding(
                                get: { volume },
                                set: { newValue in
                                    self.volume = newValue
                                    audioManager.setVolume(newValue, for: device, direction: direction)
                                }
                            ),
                            in: 0...1
                        )
                        Text(volume.formatted(.percent.precision(.fractionLength(0))))
                            .monospacedDigit()
                            .frame(width: 42, alignment: .trailing)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("Volume control not available for this device")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 4)
            if !isDefault {
                Button("Use", systemImage: "checkmark") {
                    audioManager.selectDefault(device, for: direction)
                }
                .labelStyle(.iconOnly)
                .help("Set as default \(direction == .output ? "output" : "input") device")
            }
        }
        .padding(.vertical, 4)
        .task(id: device.id) {
            volume = audioManager.volume(for: device, direction: direction)
        }
    }
}
