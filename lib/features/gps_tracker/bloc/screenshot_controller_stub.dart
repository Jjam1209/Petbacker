/// Web stub for screenshot capture – not supported on web.
abstract class ScreenshotCapture {
  Future<String?> captureAndSave();
}

class WebScreenshotCapture implements ScreenshotCapture {
  @override
  Future<String?> captureAndSave() async => null;
}

ScreenshotCapture createScreenshotCapture([dynamic controller]) =>
    WebScreenshotCapture();
