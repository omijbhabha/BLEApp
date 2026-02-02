import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Service for exporting audio files to external devices
class AudioExportService {
  /// Copy asset to temporary directory and return the file path
  /// Required because assets cannot be directly shared
  Future<File> _copyAssetToTemp(String assetPath, String fileName) async {
    try {
      // Load asset as bytes
      final ByteData data = await rootBundle.load(assetPath);
      final Uint8List bytes = data.buffer.asUint8List();

      // Get temporary directory
      final Directory tempDir = await getTemporaryDirectory();
      final String filePath = '${tempDir.path}/$fileName';

      // Write to temp file
      final File file = File(filePath);
      await file.writeAsBytes(bytes);

      return file;
    } catch (e) {
      throw Exception('Failed to copy asset to temp: $e');
    }
  }

  /// Export audio file using platform-specific sharing
  /// Android: Triggers system share sheet which includes Bluetooth
  /// iOS: Uses share sheet with AirDrop and available services
  Future<bool> exportAudioFile(String assetPath, String fileName) async {
    try {
      // Copy asset to temporary location
      final File tempFile = await _copyAssetToTemp(assetPath, fileName);

      // Share using platform share sheet
      // On Android: User can select Bluetooth from share options
      // On iOS: Share sheet includes AirDrop and nearby sharing
      final XFile xFile = XFile(tempFile.path, mimeType: 'audio/mp4');
      
      await Share.shareXFiles(
        [xFile],
        subject: fileName,
        text: 'Sharing meme audio: $fileName',
      );

      return true;
    } catch (e) {
      print('Export failed: $e');
      return false;
    }
  }

  /// Export multiple audio files
  Future<bool> exportMultipleFiles(List<String> assetPaths, List<String> fileNames) async {
    if (assetPaths.length != fileNames.length) {
      throw ArgumentError('Asset paths and file names must have same length');
    }

    try {
      List<XFile> xFiles = [];

      for (int i = 0; i < assetPaths.length; i++) {
        final File tempFile = await _copyAssetToTemp(assetPaths[i], fileNames[i]);
        xFiles.add(XFile(tempFile.path, mimeType: 'audio/mp4'));
      }

      await Share.shareXFiles(
        xFiles,
        subject: 'Meme Audio Files',
        text: 'Sharing ${xFiles.length} meme audio clips',
      );

      return true;
    } catch (e) {
      print('Multiple export failed: $e');
      return false;
    }
  }

  /// Get platform-specific export description
  static String getExportDescription() {
    if (Platform.isAndroid) {
      // TODO: Android 12+ may require additional Bluetooth permissions
      return 'Share via Bluetooth, Email, or other apps';
    } else if (Platform.isIOS) {
      // TODO: AirDrop requires WiFi/Bluetooth enabled and compatible devices
      return 'Share via AirDrop or other services';
    } else {
      return 'Share file';
    }
  }
}
