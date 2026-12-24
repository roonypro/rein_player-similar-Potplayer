import 'dart:ui';

class CaptureRegion {
  const CaptureRegion({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final int x;
  final int y;
  final int width;
  final int height;

  bool fitsWithin(Size size) =>
      x >= 0 &&
      y >= 0 &&
      width > 0 &&
      height > 0 &&
      x + width <= size.width &&
      y + height <= size.height;

  Rect toRect() => Rect.fromLTWH(
        x.toDouble(),
        y.toDouble(),
        width.toDouble(),
        height.toDouble(),
      );

  static CaptureRegion fromDisplaySelection({
    required Rect selection,
    required Size displaySize,
    required Size imageSize,
  }) {
    if (displaySize.width <= 0 ||
        displaySize.height <= 0 ||
        imageSize.width <= 0 ||
        imageSize.height <= 0) {
      throw ArgumentError('Capture image and display dimensions must be > 0.');
    }

    final left = selection.left.clamp(0.0, displaySize.width);
    final top = selection.top.clamp(0.0, displaySize.height);
    final right = selection.right.clamp(0.0, displaySize.width);
    final bottom = selection.bottom.clamp(0.0, displaySize.height);
    if (right - left < 1 || bottom - top < 1) {
      throw ArgumentError('Select a region with a positive width and height.');
    }

    final x = (left * imageSize.width / displaySize.width).floor();
    final y = (top * imageSize.height / displaySize.height).floor();
    final rightPixel = (right * imageSize.width / displaySize.width).ceil();
    final bottomPixel = (bottom * imageSize.height / displaySize.height).ceil();
    return CaptureRegion(
      x: x,
      y: y,
      width: rightPixel - x,
      height: bottomPixel - y,
    );
  }
}
