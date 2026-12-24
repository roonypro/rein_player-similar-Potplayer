import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/tools/models/capture_region.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

class CaptureAreaSelectionDialog extends StatefulWidget {
  const CaptureAreaSelectionDialog({
    required this.screenshotBytes,
    super.key,
  });

  final Uint8List screenshotBytes;

  @override
  State<CaptureAreaSelectionDialog> createState() =>
      _CaptureAreaSelectionDialogState();
}

class _CaptureAreaSelectionDialogState
    extends State<CaptureAreaSelectionDialog> {
  ui.Image? _screenshot;
  Rect? _selection;
  String? _error;
  Offset? _dragStart;

  @override
  void initState() {
    super.initState();
    _loadScreenshot();
  }

  @override
  void dispose() {
    _screenshot?.dispose();
    super.dispose();
  }

  Future<void> _loadScreenshot() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.screenshotBytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _screenshot = frame.image);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  void _updateSelection(Offset start, Offset current) {
    final image = _screenshot;
    if (image == null) return;
    final size = Size(image.width.toDouble(), image.height.toDouble());
    final left = start.dx.clamp(0.0, size.width);
    final top = start.dy.clamp(0.0, size.height);
    final right = current.dx.clamp(0.0, size.width);
    final bottom = current.dy.clamp(0.0, size.height);
    setState(() {
      _selection = Rect.fromLTRB(
        left < right ? left : right,
        top < bottom ? top : bottom,
        left > right ? left : right,
        top > bottom ? top : bottom,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final image = _screenshot;
    return Dialog(
      backgroundColor: RpColors.gray_900,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980, maxHeight: 760),
        child: SizedBox(
          width: 900,
          height: 680,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    LocaleKeys.captureSelectionTitle.tr,
                    style: const TextStyle(
                      color: RpColors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    LocaleKeys.captureSelectionInstructions.tr,
                    style: const TextStyle(color: RpColors.white_300),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Center(
                    child: _error != null
                        ? Text(
                            LocaleKeys.captureSelectionLoadFailed.trParams(
                              {'error': _error!},
                            ),
                            style: const TextStyle(color: Colors.redAccent),
                          )
                        : image == null
                            ? const CircularProgressIndicator()
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final aspectRatio =
                                      image.width / image.height;
                                  var displayWidth = constraints.maxWidth;
                                  var displayHeight =
                                      displayWidth / aspectRatio;
                                  if (displayHeight > constraints.maxHeight) {
                                    displayHeight = constraints.maxHeight;
                                    displayWidth = displayHeight * aspectRatio;
                                  }
                                  final displaySize =
                                      Size(displayWidth, displayHeight);
                                  final sourceSize = Size(
                                    image.width.toDouble(),
                                    image.height.toDouble(),
                                  );
                                  final selection = _selection;
                                  final displaySelection = selection == null
                                      ? null
                                      : Rect.fromLTRB(
                                          selection.left *
                                              displaySize.width /
                                              sourceSize.width,
                                          selection.top *
                                              displaySize.height /
                                              sourceSize.height,
                                          selection.right *
                                              displaySize.width /
                                              sourceSize.width,
                                          selection.bottom *
                                              displaySize.height /
                                              sourceSize.height,
                                        );
                                  return SizedBox(
                                    width: displayWidth,
                                    height: displayHeight,
                                    child: GestureDetector(
                                      onPanStart: (details) {
                                        _dragStart = details.localPosition *
                                            sourceSize.width /
                                            displaySize.width;
                                        _updateSelection(
                                          _dragStart!,
                                          _dragStart!,
                                        );
                                      },
                                      onPanUpdate: (details) {
                                        final start = _dragStart;
                                        if (start == null) return;
                                        _updateSelection(
                                          start,
                                          details.localPosition *
                                              sourceSize.width /
                                              displaySize.width,
                                        );
                                      },
                                      onPanEnd: (_) => _dragStart = null,
                                      child: CustomPaint(
                                        painter: _CaptureSelectionPainter(
                                          screenshot: image,
                                          selection: displaySelection,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(LocaleKeys.cancel.tr),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: image == null || _selection == null
                          ? null
                          : () {
                              try {
                                Navigator.pop(
                                  context,
                                  CaptureRegion.fromDisplaySelection(
                                    selection: _selection!,
                                    displaySize: Size(
                                      image.width.toDouble(),
                                      image.height.toDouble(),
                                    ),
                                    imageSize: Size(
                                      image.width.toDouble(),
                                      image.height.toDouble(),
                                    ),
                                  ),
                                );
                              } on ArgumentError catch (error) {
                                setState(() => _error = error.message);
                              }
                            },
                      child: Text(LocaleKeys.captureUseSelection.tr),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CaptureSelectionPainter extends CustomPainter {
  const _CaptureSelectionPainter({
    required this.screenshot,
    required this.selection,
  });

  final ui.Image screenshot;
  final Rect? selection;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawImageRect(
      screenshot,
      Rect.fromLTWH(
        0,
        0,
        screenshot.width.toDouble(),
        screenshot.height.toDouble(),
      ),
      bounds,
      Paint(),
    );
    final selected = selection;
    final dimPaint = Paint()..color = Colors.black.withValues(alpha: 0.45);
    if (selected == null || selected.isEmpty) {
      canvas.drawRect(bounds, dimPaint);
      return;
    }
    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(bounds),
      Path()..addRect(selected),
    );
    canvas.drawPath(outside, dimPaint);
    canvas.drawRect(
      selected,
      Paint()
        ..color = RpColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_CaptureSelectionPainter oldDelegate) =>
      oldDelegate.screenshot != screenshot ||
      oldDelegate.selection != selection;
}
