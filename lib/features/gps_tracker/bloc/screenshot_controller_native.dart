import 'dart:io';
import 'dart:typed_data';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';

/// Abstract class for screenshot capture + saving.
abstract class ScreenshotCapture {
  Future<String?> captureAndSave();
}

/// Native implementation using the screenshot package.
class NativeScreenshotCapture implements ScreenshotCapture {
  final ScreenshotController controller;

  NativeScreenshotCapture(this.controller);

  @override
  Future<String?> captureAndSave() async {
    final Uint8List? bytes = await controller.capture(
      delay: const Duration(milliseconds: 500),
      pixelRatio: 2.5,
    );
    if (bytes == null) throw Exception('Screenshot returned null');

    await ImageGallerySaverPlus.saveImage(
      bytes,
      quality: 95,
      name: 'petbacker_gps_${DateTime.now().millisecondsSinceEpoch}',
    );

    final dir = await getTemporaryDirectory();
    final file = File(
        '${dir.path}/petbacker_gps_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes);
    return file.path;
  }
}

ScreenshotCapture createScreenshotCapture(ScreenshotController controller) =>
    NativeScreenshotCapture(controller);
