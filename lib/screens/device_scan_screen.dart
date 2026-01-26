import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/ble_service.dart';
import 'soundboard_screen.dart';

class DeviceScanScreen extends StatefulWidget {
  const DeviceScanScreen({super.key});

  @override
  State<DeviceScanScreen> createState() => _DeviceScanScreenState();
}

class _DeviceScanScreenState extends State<DeviceScanScreen> {
  final BleService _bleService = BleService();
  bool _isScanning = false;
  bool _isConnecting = false;
  List<ScanResult> _scanResults = [];

  @override
  void initState() {
    super.initState();
    _initBluetooth();
    
    // Listen to scan results
    _bleService.scanResults.listen((results) {
      if (mounted) {
        setState(() {
          _scanResults = results;
        });
      }
    });
  }

  Future<void> _initBluetooth() async {
    // Request necessary permissions
    await _requestPermissions();
    
    // Check if Bluetooth is supported
    if (await FlutterBluePlus.isSupported == false) {
      if (mounted) {
        _showError("Bluetooth not supported on this device");
      }
    }
  }

  /// Request Bluetooth and location permissions
  /// TODO: Android requires location permission for BLE scanning
  /// TODO: iOS requires Bluetooth permission in Info.plist
  Future<void> _requestPermissions() async {
    // Android requires location for BLE scanning
    if (await Permission.bluetoothScan.isDenied) {
      await Permission.bluetoothScan.request();
    }
    if (await Permission.bluetoothConnect.isDenied) {
      await Permission.bluetoothConnect.request();
    }
    if (await Permission.location.isDenied) {
      await Permission.location.request();
    }
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
    });

    try {
      await _bleService.startScan();
    } catch (e) {
      _showError("Failed to start scan: $e");
    }

    // Auto-stop after timeout
    Future.delayed(const Duration(seconds: 15), () {
      if (mounted && _isScanning) {
        _stopScan();
      }
    });
  }

  Future<void> _stopScan() async {
    await _bleService.stopScan();
    if (mounted) {
      setState(() {
        _isScanning = false;
      });
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    setState(() {
      _isConnecting = true;
    });

    await _stopScan();

    bool success = await _bleService.connectToDevice(device);

    if (mounted) {
      setState(() {
        _isConnecting = false;
      });

      if (success) {
        // Navigate to soundboard screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SoundboardScreen(bleService: _bleService),
          ),
        );
      } else {
        _showError("Failed to connect to device");
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BLE Meme Soundboard'),
        elevation: 2,
      ),
      body: Column(
        children: [
          // Scan controls
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isScanning ? _stopScan : _startScan,
                icon: Icon(_isScanning ? Icons.stop : Icons.search),
                label: Text(_isScanning ? 'Stop Scan' : 'Start Scan'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ),

          // Scanning indicator
          if (_isScanning)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Scanning for devices...'),
                ],
              ),
            ),

          // Device list
          Expanded(
            child: _scanResults.isEmpty
                ? Center(
                    child: Text(
                      _isScanning
                          ? 'Looking for devices...'
                          : 'Tap "Start Scan" to find BLE devices',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 16,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: _scanResults.length,
                    itemBuilder: (context, index) {
                      final result = _scanResults[index];
                      final device = result.device;
                      final deviceName = device.platformName.isEmpty
                          ? 'Unknown Device'
                          : device.platformName;

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          leading: const Icon(
                            Icons.bluetooth,
                            color: Colors.blue,
                            size: 36,
                          ),
                          title: Text(
                            deviceName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            device.remoteId.toString(),
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: () => _connectToDevice(device),
                        ),
                      );
                    },
                  ),
          ),

          // Connection indicator
          if (_isConnecting)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.blue[50],
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(width: 16),
                  Text('Connecting to device...'),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _bleService.stopScan();
    super.dispose();
  }
}
