import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/ble_service.dart';
import '../utils/audio_loader.dart';

class SoundboardScreen extends StatefulWidget {
  final BleService bleService;

  const SoundboardScreen({
    super.key,
    required this.bleService,
  });

  @override
  State<SoundboardScreen> createState() => _SoundboardScreenState();
}

class _SoundboardScreenState extends State<SoundboardScreen> {
  bool _isTransferring = false;
  double _transferProgress = 0.0;
  String? _currentClipName;
  Map<String, Uint8List>? _preloadedClips;
  bool _isPreloading = true;
  int _selectedSlot = 1; // Default button slot

  @override
  void initState() {
    super.initState();
    _preloadAudioClips();
    
    // Listen to transfer progress
    widget.bleService.transferProgress.listen((progress) {
      if (mounted) {
        setState(() {
          _transferProgress = progress;
          if (progress >= 1.0) {
            // Reset after a short delay
            Future.delayed(const Duration(milliseconds: 500), () {
              if (mounted) {
                setState(() {
                  _isTransferring = false;
                  _currentClipName = null;
                });
              }
            });
          }
        });
      }
    });

    // Listen to connection state
    widget.bleService.connectionState.listen((isConnected) {
      if (mounted && !isConnected) {
        _showError("Device disconnected");
        Navigator.pop(context);
      }
    });
  }

  /// Preload all audio clips for faster sending
  Future<void> _preloadAudioClips() async {
    try {
      final clips = await AudioLoader.preloadAllClips();
      if (mounted) {
        setState(() {
          _preloadedClips = clips;
          _isPreloading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isPreloading = false;
        });
        _showError("Failed to load audio clips: $e");
      }
    }
  }

  /// Send a meme clip to the connected BLE device
  Future<void> _sendMemeClip(MemeClip clip) async {
    if (_isTransferring) return;

    setState(() {
      _isTransferring = true;
      _transferProgress = 0.0;
      _currentClipName = clip.displayName;
    });

    try {
      // Get audio data from preloaded clips or load on demand
      Uint8List audioData;
      if (_preloadedClips != null && _preloadedClips!.containsKey(clip.name)) {
        audioData = _preloadedClips![clip.name]!;
      } else {
        audioData = await AudioLoader.loadMemeClip(clip.name);
      }

      // Send via BLE with selected button slot
      bool success = await widget.bleService.sendAudioData(audioData, buttonSlot: _selectedSlot);

      if (mounted) {
        if (success) {
          _showSuccess("Sent ${clip.displayName}!");
        } else {
          setState(() {
            _isTransferring = false;
            _currentClipName = null;
          });
          _showError("Failed to send audio");
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isTransferring = false;
          _currentClipName = null;
        });
        _showError("Error: $e");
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

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Widget _buildMemeButton(MemeClip clip) {
    final isCurrentClip = _currentClipName == clip.displayName;
    final isDisabled = _isTransferring && !isCurrentClip;

    return Card(
      elevation: isDisabled ? 1 : 4,
      child: InkWell(
        onTap: isDisabled ? null : () => _sendMemeClip(clip),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Emoji
              Text(
                clip.emoji,
                style: const TextStyle(fontSize: 48),
              ),
              const SizedBox(height: 12),
              
              // Clip name
              Text(
                clip.displayName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDisabled ? Colors.grey : Colors.black87,
                ),
              ),
              
              // Progress indicator for current clip
              if (isCurrentClip && _isTransferring)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    children: [
                      LinearProgressIndicator(
                        value: _transferProgress,
                        backgroundColor: Colors.grey[300],
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(_transferProgress * 100).toInt()}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Soundboard'),
            Text(
              widget.bleService.connectedDeviceName ?? 'Unknown Device',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bluetooth_disabled),
            tooltip: 'Disconnect',
            onPressed: () async {
              await widget.bleService.disconnect();
              if (mounted) {
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: _isPreloading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading audio clips...'),
                ],
              ),
            )
          : Column(
              children: [
                // Status banner
                if (_isTransferring)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    color: Colors.blue[50],
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 12),
                        Text('Sending $_currentClipName...'),
                      ],
                    ),
                  ),

                // Button slot selector
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    border: Border(
                      bottom: BorderSide(color: Colors.grey[300]!),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Button Slot:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 12),
                      ...List.generate(4, (index) {
                        final slot = index + 1;
                        final isSelected = _selectedSlot == slot;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(slot.toString()),
                            selected: isSelected,
                            onSelected: _isTransferring ? null : (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedSlot = slot;
                                });
                              }
                            },
                            selectedColor: Colors.blue,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // Meme buttons grid
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 1.0,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: AudioLoader.memeClips.length,
                      itemBuilder: (context, index) {
                        return _buildMemeButton(AudioLoader.memeClips[index]);
                      },
                    ),
                  ),
                ),

                // Connection info
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    border: Border(
                      top: BorderSide(color: Colors.grey[300]!),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bluetooth_connected, color: Colors.blue[700]),
                      const SizedBox(width: 8),
                      Text(
                        'Connected to ${widget.bleService.connectedDeviceName ?? "device"}',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  @override
  void dispose() {
    // Don't dispose the BLE service here as it's managed by the parent
    super.dispose();
  }
}
