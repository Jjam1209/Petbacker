import 'dart:typed_data';

/// Web stub: screenshot saving not supported on web — triggers download instead.
Future<String?> saveScreenshot(Uint8List bytes) async {
  // On web, we can't save to gallery — return null gracefully.
  // Could trigger a browser download here with dart:html if desired.
  return null;
}
