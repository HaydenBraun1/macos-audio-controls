# macOS Audio Controls

A small SwiftUI starter app for inspecting and controlling audio devices attached to a Mac. It lists input and output devices, shows the current system defaults, lets you change those defaults, and displays a volume slider when a device exposes a controllable Core Audio volume property.

## Requirements

- macOS 14 or later
- Swift 6 toolchain

## Run

```sh
swift run
```

You can also open the package in Xcode and run the `AudioControls` executable target.

## Notes

Volume support depends on the device and its driver. Many built-in and USB devices do not expose a hardware volume property; for those devices the app reports that volume control is unavailable. This is a starter project, not a system-wide audio effects or mixer application.

## License

MIT
