import 'dart:io';
import 'dart:typed_data';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Native (iOS/Android) screenshot saving implementation.
Future<String?> saveScreenshot(Uint8List bytes) async {
  // Save to gallery
  await ImageGallerySaverPlus.saveImage(
    bytes,
    quality: 95,
    name: 'petbacker_gps_${DateTime.now().millisecondsSinceEpoch}',
  );

  // Also save to temp for sharing
  final dir = await getTemporaryDirectory();
  final file = File(
      '${dir.path}/petbacker_gps_${DateTime.now().millisecondsSinceEpoch}.png');
  await file.writeAsBytes(bytes);
  return file.path;
}
