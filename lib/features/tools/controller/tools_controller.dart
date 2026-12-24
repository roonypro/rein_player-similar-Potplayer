import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as path;
import 'package:rein_player/common/widgets/rp_snackbar.dart';
import 'package:rein_player/features/settings/models/settings.dart';
import 'package:rein_player/features/settings/controller/settings_controller.dart';
import 'package:rein_player/features/tools/helpers/capture_image_composer.dart';
import 'package:rein_player/features/tools/models/capture_region.dart';
import 'package:rein_player/features/tools/views/capture_area_selection_dialog.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';
import 'package:url_launcher/url_launcher.dart';

class ToolsController extends GetxController {
  static ToolsController get to => Get.find();

  static const MethodChannel _channel =
      MethodChannel('rein_player/native_playback');

  void openBrowserWindow(BuildContext context) {
    unawaited(_openBrowserWindow(context));
  }

  Future<void> _openBrowserWindow(BuildContext context) async {
    final urlController = TextEditingController(text: 'https://');
    try {
      final url = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: RpColors.gray_900,
          title: Text(
            LocaleKeys.browserWindowTitle.tr,
            style: const TextStyle(color: RpColors.white),
          ),
          content: TextField(
            controller: urlController,
            autofocus: true,
            keyboardType: TextInputType.url,
            style: const TextStyle(color: RpColors.white),
            decoration: InputDecoration(
              labelText: LocaleKeys.browserAddress.tr,
            ),
            onSubmitted: (value) => Navigator.pop(dialogContext, value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(LocaleKeys.browserCancel.tr),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, urlController.text.trim()),
              child: Text(LocaleKeys.browserOpen.tr),
            ),
          ],
        ),
      );
      if (url == null) return;
      final uri = Uri.tryParse(url.trim());
      if (uri == null ||
          !const {'http', 'https'}.contains(uri.scheme) ||
          uri.host.isEmpty) {
        throw FormatException(LocaleKeys.browserInvalidAddress.tr);
      }
      if (Platform.isLinux) {
        final opened = await _channel.invokeMethod<bool>(
          'openBrowserWindow',
          {'url': uri.toString()},
        );
        if (opened != true) {
          throw StateError('The in-app browser could not be opened.');
        }
      } else if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('No browser could open ${uri.toString()}.');
      }
    } catch (error) {
      RpSnackbar.error(
        message: LocaleKeys.browserOpenFailed.trParams({'error': '$error'}),
      );
    } finally {
      urlController.dispose();
    }
  }

  Future<void> captureFullScreen() => _capture();

  Future<void> captureArea1() {
    final settings = SettingsController.to.settings;
    return _capture(
      x: settings.captureArea1X,
      y: settings.captureArea1Y,
      width: settings.captureArea1Width,
      height: settings.captureArea1Height,
      areaNumber: 1,
    );
  }

  Future<void> captureArea2() {
    final settings = SettingsController.to.settings;
    return _capture(
      x: settings.captureArea2X,
      y: settings.captureArea2Y,
      width: settings.captureArea2Width,
      height: settings.captureArea2Height,
      areaNumber: 2,
    );
  }

  Future<void> setCapturePipPrimaryArea(int areaNumber) async {
    if (!Platform.isLinux) {
      RpSnackbar.error(
        message: LocaleKeys.capturePipUnsupported.tr,
      );
      return;
    }
    if (areaNumber != 1 && areaNumber != 2) {
      RpSnackbar.error(message: LocaleKeys.capturePipConfigureAreas.tr);
      return;
    }

    await SettingsController.to.updateCapturePipPrimaryArea(areaNumber);
    RpSnackbar.success(
      message: LocaleKeys.capturePipPrimaryAreaSelected.trParams(
        {'area': '$areaNumber'},
      ),
    );
  }

  Future<void> capturePip() async {
    final settings = SettingsController.to.settings;
    if (!settings.capturePipEnabled) {
      RpSnackbar.error(message: LocaleKeys.capturePipDisabled.tr);
      return;
    }

    final selectedPrimary = settings.capturePipPrimaryArea;
    final primary = _captureRegion(settings, selectedPrimary);
    final secondary = _captureRegion(settings, selectedPrimary == 1 ? 2 : 1);
    if (primary.width <= 0 ||
        primary.height <= 0 ||
        secondary.width <= 0 ||
        secondary.height <= 0) {
      RpSnackbar.error(
        message: LocaleKeys.capturePipConfigureAreas.tr,
      );
      return;
    }

    try {
      final screenshotBytes = await _captureScreenshotBytes();
      final pipBytes = await composePictureInPicturePng(
        screenshotBytes: screenshotBytes,
        primaryRegion: primary,
        secondaryRegion: secondary,
        sizePercent: settings.capturePipSizePercent,
        horizontalPosition: settings.capturePipHorizontalPosition,
        verticalPosition: settings.capturePipVerticalPosition,
      );
      final outputDirectory = await _outputDirectory();
      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final outputPath = path.join(
        outputDirectory.path,
        'rein-player-pip-area-$selectedPrimary-$timestamp.png',
      );
      await File(outputPath).writeAsBytes(pipBytes, flush: true);
      RpSnackbar.success(
        message: LocaleKeys.capturePipSaved.trParams({'path': outputPath}),
      );
    } catch (error) {
      RpSnackbar.error(
        message: LocaleKeys.capturePipFailed.trParams({'error': '$error'}),
      );
    }
  }

  Future<void> selectCaptureArea(
    int areaNumber, {
    bool closeSettingsModal = false,
  }) async {
    if (!Platform.isLinux || (areaNumber != 1 && areaNumber != 2)) {
      RpSnackbar.error(
        message: LocaleKeys.captureAreaSelectionUnsupported.tr,
      );
      return;
    }

    if (Get.context == null) {
      RpSnackbar.error(
        message: LocaleKeys.captureAreaSelectionFailed.trParams(
          {'error': 'Could not open the screen area selector.'},
        ),
      );
      return;
    }

    if (closeSettingsModal) Get.back();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    try {
      final screenshotBytes = await _captureScreenshotBytes();
      final region = await Get.dialog<CaptureRegion>(
        CaptureAreaSelectionDialog(screenshotBytes: screenshotBytes),
        barrierDismissible: false,
      );
      if (region == null) return;

      final settings = SettingsController.to.settings;
      await SettingsController.to.updateCaptureSettings(
        area1X: areaNumber == 1 ? region.x : settings.captureArea1X,
        area1Y: areaNumber == 1 ? region.y : settings.captureArea1Y,
        area1Width: areaNumber == 1 ? region.width : settings.captureArea1Width,
        area1Height:
            areaNumber == 1 ? region.height : settings.captureArea1Height,
        area2X: areaNumber == 2 ? region.x : settings.captureArea2X,
        area2Y: areaNumber == 2 ? region.y : settings.captureArea2Y,
        area2Width: areaNumber == 2 ? region.width : settings.captureArea2Width,
        area2Height:
            areaNumber == 2 ? region.height : settings.captureArea2Height,
        outputDirectory: settings.captureOutputDirectory,
        pipEnabled: settings.capturePipEnabled,
        pipPrimaryArea: settings.capturePipPrimaryArea,
        pipSizePercent: settings.capturePipSizePercent,
        pipHorizontalPosition: settings.capturePipHorizontalPosition,
        pipVerticalPosition: settings.capturePipVerticalPosition,
      );
      RpSnackbar.success(
        message: LocaleKeys.captureAreaSaved.trParams({
          'area': '$areaNumber',
          'width': '${region.width}',
          'height': '${region.height}',
        }),
      );
    } catch (error) {
      RpSnackbar.error(
        message: LocaleKeys.captureAreaSelectionFailed.trParams(
          {'error': '$error'},
        ),
      );
    }
  }

  Future<void> _capture({
    int? x,
    int? y,
    int? width,
    int? height,
    int? areaNumber,
  }) async {
    if (!Platform.isLinux) {
      RpSnackbar.error(
        message: 'Desktop screen capture is available on Linux only.',
      );
      return;
    }
    if (areaNumber != null &&
        (width == null ||
            height == null ||
            width <= 0 ||
            height <= 0 ||
            x == null ||
            y == null)) {
      RpSnackbar.error(
        message: 'Configure a positive width and height for capture area '
            '$areaNumber first.',
      );
      return;
    }

    try {
      final outputDirectory = await _outputDirectory();
      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final suffix = areaNumber == null ? 'fullscreen' : 'area-$areaNumber';
      final outputPath =
          path.join(outputDirectory.path, 'rein-player-$suffix-$timestamp.png');
      final savedPath = await _channel.invokeMethod<String>(
        'captureScreen',
        {
          'outputPath': outputPath,
          'x': x ?? 0,
          'y': y ?? 0,
          'width': width ?? 0,
          'height': height ?? 0,
        },
      );
      if (savedPath == null || savedPath.isEmpty) {
        throw StateError('The screen capture backend returned no file path.');
      }
      RpSnackbar.success(message: 'Screenshot saved to $savedPath');
    } catch (error) {
      RpSnackbar.error(message: 'Screen capture failed: $error');
    }
  }

  Future<Directory> _outputDirectory() async {
    final configured = SettingsController.to.settings.captureOutputDirectory;
    final home = Platform.environment['HOME'];
    final outputPath = configured.isNotEmpty
        ? configured
        : path.join(home ?? Directory.current.path, 'Pictures', 'ReinPlayer');
    final directory = Directory(outputPath);
    await directory.create(recursive: true);
    return directory;
  }

  Future<Uint8List> _captureScreenshotBytes() async {
    final temporaryDirectory =
        await Directory.systemTemp.createTemp('rein-player-capture-');
    try {
      final outputPath = path.join(temporaryDirectory.path, 'screen.png');
      final savedPath = await _channel.invokeMethod<String>(
        'captureScreen',
        {
          'outputPath': outputPath,
          'x': 0,
          'y': 0,
          'width': 0,
          'height': 0,
        },
      );
      if (savedPath == null || savedPath.isEmpty) {
        throw StateError('The screen capture backend returned no file path.');
      }
      return await File(savedPath).readAsBytes();
    } finally {
      await temporaryDirectory.delete(recursive: true);
    }
  }

  CaptureRegion _captureRegion(Settings settings, int areaNumber) {
    return areaNumber == 1
        ? CaptureRegion(
            x: settings.captureArea1X,
            y: settings.captureArea1Y,
            width: settings.captureArea1Width,
            height: settings.captureArea1Height,
          )
        : CaptureRegion(
            x: settings.captureArea2X,
            y: settings.captureArea2Y,
            width: settings.captureArea2Width,
            height: settings.captureArea2Height,
          );
  }
}
