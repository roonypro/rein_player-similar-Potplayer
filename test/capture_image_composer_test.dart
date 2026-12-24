import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:rein_player/features/tools/helpers/capture_image_composer.dart';
import 'package:rein_player/features/tools/models/capture_region.dart';

void main() {
  test('screen selection scales preview coordinates to screenshot pixels', () {
    final region = CaptureRegion.fromDisplaySelection(
      selection: const ui.Rect.fromLTRB(10, 5, 40, 25),
      displaySize: const ui.Size(100, 50),
      imageSize: const ui.Size(200, 100),
    );

    expect(region.x, 20);
    expect(region.y, 10);
    expect(region.width, 60);
    expect(region.height, 40);
  });

  test('PIP composition crops primary and overlays the secondary area',
      () async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawColor(const ui.Color(0xFFFF0000), ui.BlendMode.src);
    canvas.drawRect(
      const ui.Rect.fromLTWH(8, 8, 8, 8),
      ui.Paint()..color = const ui.Color(0xFF0000FF),
    );
    final sourceImage = await recorder.endRecording().toImage(16, 16);
    final screenshotData =
        await sourceImage.toByteData(format: ui.ImageByteFormat.png);
    sourceImage.dispose();

    final output = await composePictureInPicturePng(
      screenshotBytes: screenshotData!.buffer.asUint8List(),
      primaryRegion: const CaptureRegion(x: 0, y: 0, width: 8, height: 8),
      secondaryRegion: const CaptureRegion(x: 8, y: 8, width: 8, height: 8),
      sizePercent: 40,
      horizontalPosition: 0,
      verticalPosition: 0,
    );
    final codec = await ui.instantiateImageCodec(output);
    final frame = await codec.getNextFrame();
    codec.dispose();
    final pixels =
        await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);

    expect(frame.image.width, 8);
    expect(frame.image.height, 8);
    const primaryPixel = (7 * 8 + 7) * 4;
    const pipPixel = (1 * 8 + 1) * 4;
    expect(pixels!.getUint8(primaryPixel), greaterThan(250));
    expect(pixels.getUint8(primaryPixel + 2), lessThan(5));
    expect(pixels.getUint8(pipPixel), lessThan(5));
    expect(pixels.getUint8(pipPixel + 2), greaterThan(250));
    frame.image.dispose();
  });
}
