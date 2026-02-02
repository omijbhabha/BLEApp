import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// BLE service for communicating with meme audio receiver peripherals
class BleService {
  // Service and characteristic UUIDs
  static final Guid serviceUuid = Guid("12345678-1234-5678-1234-56789abcdef0");
  static final Guid controlCharUuid = Guid("12345678-1234-5678-1234-56789abcdef1");
  static final Guid dataCharUuid = Guid("12345678-1234-5678-1234-56789abcdef2");

  // Maximum chunk size for BLE writes
  static const int maxChunkSize = 200;

  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _controlChar;
  BluetoothCharacteristic? _dataChar;

  // Stream controllers for state management
  final _scanResultsController = StreamController<List<ScanResult>>.broadcast();
  final _connectionStateController = StreamController<bool>.broadcast();
  final _transferProgressController = StreamController<double>.broadcast();

  Stream<List<ScanResult>> get scanResults => _scanResultsController.stream;
  Stream<bool> get connectionState => _connectionStateController.stream;
  Stream<double> get transferProgress => _transferProgressController.stream;

  final List<ScanResult> _scanResultsList = [];

  /// Start scanning for BLE devices with our service UUID
  Future<void> startScan() async {
    _scanResultsList.clear();
    _scanResultsController.add([]);

    // Start scanning with service UUID filter
    await FlutterBluePlus.startScan(
      withServices: [serviceUuid],
      timeout: const Duration(seconds: 15),
    );

    // Listen to scan results
    FlutterBluePlus.scanResults.listen((results) {
      _scanResultsList.clear();
      _scanResultsList.addAll(results);
      _scanResultsController.add(List.from(_scanResultsList));
    });
  }

  /// Stop BLE scanning
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  /// Connect to a BLE device and discover services/characteristics
  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      // Disconnect from any existing device
      await disconnect();

      // Connect to the new device
      await device.connect(timeout: const Duration(seconds: 15));
      _connectedDevice = device;

      // Discover services
      List<BluetoothService> services = await device.discoverServices();

      // Find our service
      BluetoothService? targetService;
      for (var service in services) {
        if (service.uuid == serviceUuid) {
          targetService = service;
          break;
        }
      }

      if (targetService == null) {
        await disconnect();
        return false;
      }

      // Find control and data characteristics
      for (var characteristic in targetService.characteristics) {
        if (characteristic.uuid == controlCharUuid) {
          _controlChar = characteristic;
        } else if (characteristic.uuid == dataCharUuid) {
          _dataChar = characteristic;
        }
      }

      if (_controlChar == null || _dataChar == null) {
        await disconnect();
        return false;
      }

      _connectionStateController.add(true);
      return true;
    } catch (e) {
      await disconnect();
      return false;
    }
  }

  /// Disconnect from the current device
  Future<void> disconnect() async {
    if (_connectedDevice != null) {
      await _connectedDevice!.disconnect();
      _connectedDevice = null;
      _controlChar = null;
      _dataChar = null;
      _connectionStateController.add(false);
    }
  }

  /// Send audio data over BLE using the protocol
  /// Protocol:
  /// 1. Write SLOT:<1|2|3|4> to control characteristic
  /// 2. Write SIZE:<bytes> to control characteristic
  /// 3. Send data in chunks to data characteristic
  /// 4. Write END to control characteristic
  Future<bool> sendAudioData(Uint8List audioData, {int buttonSlot = 1}) async {
    if (_controlChar == null || _dataChar == null) {
      return false;
    }

    try {
      _transferProgressController.add(0.0);

      // Step 1: Send button slot assignment
      String slotCommand = "SLOT:$buttonSlot";
      await _controlChar!.write(slotCommand.codeUnits, withoutResponse: false);

      // Step 2: Send size
      String sizeCommand = "SIZE:${audioData.length}";
      await _controlChar!.write(sizeCommand.codeUnits, withoutResponse: false);

      // Step 3: Send data in chunks
      int totalBytes = audioData.length;
      int sentBytes = 0;

      while (sentBytes < totalBytes) {
        int chunkSize = (totalBytes - sentBytes) > maxChunkSize
            ? maxChunkSize
            : (totalBytes - sentBytes);

        Uint8List chunk = audioData.sublist(sentBytes, sentBytes + chunkSize);
        await _dataChar!.write(chunk, withoutResponse: true);

        sentBytes += chunkSize;

        // Update progress
        double progress = sentBytes / totalBytes;
        _transferProgressController.add(progress);

        // Small delay to avoid overwhelming the BLE stack
        await Future.delayed(const Duration(milliseconds: 10));
      }

      // Step 4: Send END command
      await _controlChar!.write("END".codeUnits, withoutResponse: false);

      _transferProgressController.add(1.0);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Check if currently connected to a device
  bool get isConnected => _connectedDevice != null;

  /// Get the connected device name
  String? get connectedDeviceName => _connectedDevice?.platformName;

  /// Dispose resources
  void dispose() {
    _scanResultsController.close();
    _connectionStateController.close();
    _transferProgressController.close();
  }
}
