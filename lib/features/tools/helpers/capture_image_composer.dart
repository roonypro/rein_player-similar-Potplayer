import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:rein_player/features/tools/models/capture_region.dart';

Future<Uint8List> composePictureInPicturePng({
  required Uint8List screenshotBytes,
  required CaptureRegion primaryRegion,
  required CaptureRegion secondaryRegion,
  required int sizePercent,
  required int horizontalPosition,
  required int verticalPosition,
}) async {
  final codec = await ui.instantiateImageCodec(screenshotBytes);
  final frame = await codec.getNextFrame();
  final screenshot = frame.image;
  codec.dispose();

  try {
    final imageSize = ui.Size(
      screenshot.width.toDouble(),
      screenshot.height.toDouble(),
    );
    if (!primaryRegion.fitsWithin(imageSize) ||
        !secondaryRegion.fitsWithin(imageSize)) {
      throw StateError('A configured PIP area is outside the captured screen.');
    }
    if (sizePercent < 10 || sizePercent > 90) {
      throw RangeError.range(sizePercent, 10, 90, 'sizePercent');
    }
    if (horizontalPosition < 0 ||
        horizontalPosition > 100 ||
        verticalPosition < 0 ||
        verticalPosition > 100) {
      throw RangeError('PIP positions must be between 0 and 100.');
    }

    final primary = primaryRegion.toRect();
    final secondary = secondaryRegion.toRect();
    final outputSize = ui.Size(primary.width, primary.height);
    final targetLimit = outputSize.shortestSide * sizePercent / 100;
    final scale = targetLimit /
        (secondary.width > secondary.height
            ? secondary.width
            : secondary.height);
    final pipSize = ui.Size(secondary.width * scale, secondary.height * scale);
    final center = ui.Offset(
      outputSize.width * horizontalPosition / 100,
      outputSize.height * verticalPosition / 100,
    );
    final left = (center.dx - pipSize.width / 2)
        .clamp(0.0, outputSize.width - pipSize.width)
        .toDouble();
    final top = (center.dy - pipSize.height / 2)
        .clamp(0.0, outputSize.height - pipSize.height)
        .toDouble();
    final pipRect = ui.Rect.fromLTWH(left, top, pipSize.width, pipSize.height);

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final outputRect =
        ui.Rect.fromLTWH(0, 0, outputSize.width, outputSize.height);
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.high;
    canvas.drawImageRect(screenshot, primary, outputRect, paint);
    canvas.drawImageRect(screenshot, secondary, pipRect, paint);
    canvas.drawRect(
      pipRect,
      ui.Paint()
        ..color = const ui.Color(0xFFFFFFFF)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(
          outputSize.width.ceil(), outputSize.height.ceil());
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) {
          throw StateError('Could not encode the PIP screenshot.');
        }
        return data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  } finally {
    screenshot.dispose();
  }
}
