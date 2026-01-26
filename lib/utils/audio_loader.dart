import 'package:flutter/services.dart';

/// Model for a meme audio clip
class MemeClip {
  final String name;
  final String displayName;
  final String assetPath;
  final String emoji;

  MemeClip({
    required this.name,
    required this.displayName,
    required this.assetPath,
    required this.emoji,
  });
}

/// Utility class for loading audio assets
class AudioLoader {
  // Predefined list of meme clips
  static final List<MemeClip> memeClips = [
    MemeClip(
      name: 'vine_boom',
      displayName: 'Vine Boom',
      assetPath: 'assets/audio/vine_boom.m4a',
      emoji: '💥',
    ),
    MemeClip(
      name: 'bruh',
      displayName: 'Bruh',
      assetPath: 'assets/audio/bruh.m4a',
      emoji: '😑',
    ),
    MemeClip(
      name: 'airhorn',
      displayName: 'Airhorn',
      assetPath: 'assets/audio/airhorn.m4a',
      emoji: '📢',
    ),
  ];

  /// Load audio file from assets as bytes
  static Future<Uint8List> loadAudioBytes(String assetPath) async {
    try {
      final ByteData data = await rootBundle.load(assetPath);
      return data.buffer.asUint8List();
    } catch (e) {
      throw Exception('Failed to load audio asset: $assetPath - $e');
    }
  }

  /// Load a specific meme clip by name
  static Future<Uint8List> loadMemeClip(String name) async {
    final clip = memeClips.firstWhere(
      (c) => c.name == name,
      orElse: () => throw Exception('Meme clip not found: $name'),
    );
    return loadAudioBytes(clip.assetPath);
  }

  /// Preload all meme clips into memory (optional optimization)
  static Future<Map<String, Uint8List>> preloadAllClips() async {
    final Map<String, Uint8List> preloadedClips = {};
    
    for (var clip in memeClips) {
      try {
        preloadedClips[clip.name] = await loadAudioBytes(clip.assetPath);
      } catch (e) {
        // Continue loading other clips even if one fails
        print('Failed to preload ${clip.name}: $e');
      }
    }
    
    return preloadedClips;
  }
}
