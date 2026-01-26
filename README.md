# BLE Meme Soundboard

A complete Flutter mobile application that sends preloaded meme audio clips to Bluetooth Low Energy (BLE) peripherals.

## Features

- 🎵 Preloaded meme audio clips (no recording)
- 📡 BLE device scanning and connection
- 📤 Chunked audio transfer over BLE
- 📱 Material Design UI
- 🔄 Real-time transfer progress
- ✅ Works on Android and iOS

## BLE Protocol

### Service UUID
```
12345678-1234-5678-1234-56789abcdef0
```

### Characteristics

**Control Characteristic (Write)**
```
12345678-1234-5678-1234-56789abcdef1
```

**Audio Data Characteristic (Write Without Response)**
```
12345678-1234-5678-1234-56789abcdef2
```

### Transfer Protocol

1. Write `SIZE:<bytes>` to control characteristic
2. Send audio data in ≤200 byte chunks to data characteristic
3. Write `END` to control characteristic

## Project Structure

```
lib/
├── main.dart                      # App entry point
├── screens/
│   ├── device_scan_screen.dart   # BLE device scanning
│   └── soundboard_screen.dart    # Meme soundboard UI
├── services/
│   └── ble_service.dart          # BLE communication logic
└── utils/
    └── audio_loader.dart         # Audio asset management

assets/
└── audio/                        # Meme audio clips (.m4a)
    ├── vine_boom.m4a
    ├── bruh.m4a
    └── airhorn.m4a
```

## Setup Instructions

### 1. Prerequisites

- Flutter SDK (stable channel)
- Android Studio / Xcode
- Physical device (BLE doesn't work well on emulators)

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Add Audio Files

Place AAC (.m4a) audio files in `assets/audio/`:
- `vine_boom.m4a`
- `bruh.m4a`
- `airhorn.m4a`

**Audio specifications:**
- Format: AAC (.m4a)
- Mono channel
- 16-32 kbps
- 5-7 seconds duration

See `assets/audio/README.md` for detailed instructions.

### 4. Platform Configuration

#### Android

Permissions are configured in `android/app/src/main/AndroidManifest.xml`:
- Bluetooth Scan/Connect (Android 12+)
- Location (required for BLE scanning on older Android)

#### iOS

Permissions are configured in `ios/Runner/Info.plist`:
- `NSBluetoothAlwaysUsageDescription`
- `NSBluetoothPeripheralUsageDescription`

### 5. Run the App

```bash
flutter run
```

## Usage

1. **Launch App** - Opens device scan screen
2. **Tap "Start Scan"** - Scans for BLE devices with the service UUID
3. **Select Device** - Tap a discovered device to connect
4. **Send Memes** - Tap any meme button to send the audio clip

## Dependencies

- `flutter_blue_plus: ^1.32.12` - BLE communication
- `audioplayers: ^6.0.0` - Optional local playback
- `permission_handler: ^11.3.1` - Runtime permissions

## Architecture

### BleService
Handles all BLE operations:
- Device scanning
- Connection management
- Audio data transfer with chunking
- Connection state monitoring

### AudioLoader
Manages audio assets:
- Preloads clips into memory
- Provides binary data for BLE transfer
- Defines clip metadata (name, emoji, path)

### Screens
- **DeviceScanScreen**: Scans and lists BLE devices
- **SoundboardScreen**: Grid of meme buttons with transfer progress

## Troubleshooting

### No devices found
- Ensure the BLE peripheral is advertising the correct service UUID
- Check Bluetooth and location permissions
- On Android, enable location services

### Connection fails
- Verify the peripheral supports the required characteristics
- Check that characteristics have correct properties (write/write-without-response)
- Ensure device is within range

### Transfer errors
- Reduce chunk size if experiencing data loss
- Check peripheral's BLE buffer size
- Verify characteristic supports write-without-response

## Testing Without a Real BLE Peripheral

You can use these tools to simulate a BLE peripheral:

- **nRF Connect** (Android/iOS) - Create a GATT server
- **LightBlue** (iOS) - BLE peripheral simulator
- **Bluefruit Connect** (Android/iOS) - Adafruit's BLE tool

Configure the simulator with:
- Service: `12345678-1234-5678-1234-56789abcdef0`
- Control characteristic: `12345678-1234-5678-1234-56789abcdef1` (Write)
- Data characteristic: `12345678-1234-5678-1234-56789abcdef2` (Write Without Response)

## License

This project is provided as-is for educational and development purposes.

## Notes

- BLE scanning requires location permission on Android due to privacy concerns
- iOS requires Bluetooth usage descriptions in Info.plist
- Transfer speed depends on BLE connection interval and MTU size
- Audio files should be kept small (5-7 seconds) for reasonable transfer times
