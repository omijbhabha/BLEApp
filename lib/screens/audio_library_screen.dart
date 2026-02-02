import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../utils/audio_loader.dart';
import '../services/audio_export_service.dart';
import 'device_scan_screen.dart';

class AudioLibraryScreen extends StatefulWidget {
  const AudioLibraryScreen({super.key});

  @override
  State<AudioLibraryScreen> createState() => _AudioLibraryScreenState();
}

class _AudioLibraryScreenState extends State<AudioLibraryScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioExportService _exportService = AudioExportService();
  
  String? _currentlyPlayingClip;
  bool _isPlaying = false;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    
    // Listen to player state changes
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
          if (state == PlayerState.completed) {
            _currentlyPlayingClip = null;
            _isPlaying = false;
          }
        });
      }
    });
  }

  /// Play or pause audio clip
  Future<void> _togglePlayback(MemeClip clip) async {
    try {
      if (_currentlyPlayingClip == clip.name && _isPlaying) {
        // Pause current clip
        await _audioPlayer.pause();
      } else if (_currentlyPlayingClip == clip.name && !_isPlaying) {
        // Resume current clip
        await _audioPlayer.resume();
      } else {
        // Play new clip
        await _audioPlayer.stop();
        await _audioPlayer.play(AssetSource('audio/${clip.name}.m4a'));
        setState(() {
          _currentlyPlayingClip = clip.name;
        });
      }
    } catch (e) {
      _showError('Playback failed: $e');
    }
  }

  /// Export audio file to external device via system share
  Future<void> _exportClip(MemeClip clip) async {
    setState(() {
      _isExporting = true;
    });

    try {
      final success = await _exportService.exportAudioFile(
        clip.assetPath,
        '${clip.name}.m4a',
      );

      if (mounted) {
        if (success) {
          _showSuccess('Export initiated for ${clip.displayName}');
        } else {
          _showError('Export failed');
        }
      }
    } catch (e) {
      if (mounted) {
        _showError('Export error: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  /// Navigate to BLE soundboard
  void _openBleSoundboard() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DeviceScanScreen(),
      ),
    );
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
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildAudioItem(MemeClip clip) {
    final isCurrentClip = _currentlyPlayingClip == clip.name;
    final isPlayingThisClip = isCurrentClip && _isPlaying;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            // Emoji icon
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  clip.emoji,
                  style: const TextStyle(fontSize: 32),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Clip info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    clip.displayName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${clip.name}.m4a',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),

            // Play/Pause button
            IconButton(
              icon: Icon(
                isPlayingThisClip ? Icons.pause_circle : Icons.play_circle,
                size: 36,
              ),
              color: isPlayingThisClip ? Colors.blue : Colors.grey[700],
              onPressed: () => _togglePlayback(clip),
              tooltip: isPlayingThisClip ? 'Pause' : 'Play',
            ),

            // Export button
            IconButton(
              icon: const Icon(Icons.share, size: 28),
              color: Colors.green[700],
              onPressed: _isExporting ? null : () => _exportClip(clip),
              tooltip: 'Export via Bluetooth',
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Audio Library'),
        actions: [
          // Navigate to BLE soundboard
          IconButton(
            icon: const Icon(Icons.bluetooth_audio),
            tooltip: 'BLE Soundboard',
            onPressed: _openBleSoundboard,
          ),
        ],
      ),
      body: Column(
        children: [
          // Export info banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: Colors.blue[50],
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AudioExportService.getExportDescription(),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue[900],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Audio clips list
          Expanded(
            child: ListView.builder(
              itemCount: AudioLoader.memeClips.length,
              itemBuilder: (context, index) {
                return _buildAudioItem(AudioLoader.memeClips[index]);
              },
            ),
          ),

          // BLE soundboard access
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: Border(
                top: BorderSide(color: Colors.grey[300]!),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openBleSoundboard,
                icon: const Icon(Icons.bluetooth),
                label: const Text('Open BLE Soundboard'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}
