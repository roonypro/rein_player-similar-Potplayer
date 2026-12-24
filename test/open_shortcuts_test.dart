import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:rein_player/features/settings/controller/keyboard_preferences_controller.dart';
import 'package:rein_player/features/settings/models/settings.dart';
import 'package:rein_player/features/playlist/controller/playlist_controller.dart';
import 'package:rein_player/utils/localization/app_translations.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory storageDirectory;

  setUpAll(() async {
    storageDirectory =
        await Directory.systemTemp.createTemp('rein-player-open-tests-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => storageDirectory.path,
    );
    await GetStorage.init();
  });

  tearDownAll(() async {
    await GetStorage().erase();
    await storageDirectory.delete(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
  });

  test('Open and Tools actions use the PotPlayer shortcut defaults', () {
    const bindings = KeyboardPreferencesController.defaultBindings;

    expect(bindings['open_file'], LogicalKeyboardKey.keyO);
    expect(
      bindings['add_current_item_to_favorites'],
      LogicalKeyboardKey.insert,
    );
    expect(
      bindings['add_current_folder_to_favorites'],
      LogicalKeyboardKey.insert,
    );
    expect(bindings['open_url'], LogicalKeyboardKey.keyU);
    expect(bindings['open_folder'], LogicalKeyboardKey.f2);
    expect(bindings['open_remote'], LogicalKeyboardKey.f12);
    expect(bindings['open_clipboard'], LogicalKeyboardKey.keyV);
    expect(bindings['reopen_current_item'], LogicalKeyboardKey.keyY);
    expect(bindings['load_subtitle'], LogicalKeyboardKey.keyO);
    expect(bindings['reload_subtitle'], LogicalKeyboardKey.keyY);
    expect(bindings['open_screen_capture'], LogicalKeyboardKey.keyS);
    expect(bindings['open_browser_window'], LogicalKeyboardKey.f9);
    expect(
      bindings['open_screen_capture_settings'],
      LogicalKeyboardKey.f5,
    );
    expect(bindings['select_capture_area1'], LogicalKeyboardKey.f1);
    expect(bindings['select_capture_area2'], LogicalKeyboardKey.f2);
    expect(bindings['capture_pip_area1'], LogicalKeyboardKey.f3);
    expect(bindings['capture_pip_area2'], LogicalKeyboardKey.f4);
    expect(bindings['default_open_action'], LogicalKeyboardKey.f12);
    expect(bindings['open_video_device'], LogicalKeyboardKey.keyJ);
    expect(bindings['open_analog_tv'], LogicalKeyboardKey.keyW);
    expect(bindings['open_dvb'], LogicalKeyboardKey.keyK);
    expect(bindings['open_bluray'], LogicalKeyboardKey.keyD);
  });

  test('capture and PIP settings persist with usable defaults', () {
    final defaults = Settings.fromJson({});
    expect(defaults.capturePipEnabled, isFalse);
    expect(defaults.capturePipPrimaryArea, 1);
    expect(defaults.capturePipSizePercent, 50);
    expect(defaults.capturePipHorizontalPosition, 50);
    expect(defaults.capturePipVerticalPosition, 50);

    final restored = Settings.fromJson(
      Settings(
        captureArea1X: 10,
        captureArea1Y: 20,
        captureArea1Width: 300,
        captureArea1Height: 200,
        captureArea2X: 400,
        captureArea2Y: 50,
        captureArea2Width: 100,
        captureArea2Height: 80,
        captureOutputDirectory: '/tmp/captures',
        capturePipEnabled: true,
        capturePipPrimaryArea: 2,
        capturePipSizePercent: 40,
        capturePipHorizontalPosition: 75,
        capturePipVerticalPosition: 25,
      ).toJson(),
    );
    expect(restored.captureArea1X, 10);
    expect(restored.captureArea1Y, 20);
    expect(restored.captureArea1Width, 300);
    expect(restored.captureArea1Height, 200);
    expect(restored.captureArea2X, 400);
    expect(restored.captureArea2Y, 50);
    expect(restored.captureArea2Width, 100);
    expect(restored.captureArea2Height, 80);
    expect(restored.captureOutputDirectory, '/tmp/captures');
    expect(restored.capturePipEnabled, isTrue);
    expect(restored.capturePipPrimaryArea, 2);
    expect(restored.capturePipSizePercent, 40);
    expect(restored.capturePipHorizontalPosition, 75);
    expect(restored.capturePipVerticalPosition, 25);
  });

  test('remote connection port defaults track protocol and SSL settings', () {
    final controller = PlaylistController();
    addTearDown(controller.onClose);

    controller.updateRemoteProtocol('webdav');
    expect(controller.remotePort.value, 80);

    controller.updateRemoteUseSsl(true);
    expect(controller.remotePort.value, 443);

    controller.remotePort.value = 8443;
    controller.remotePortController.text = '8443';
    controller.updateRemoteUseSsl(false);
    expect(controller.remotePort.value, 8443);
  });

  test('Open actions have English and Indonesian labels', () {
    final translations = AppTranslations().keys;

    expect(
      translations['en_US']![LocaleKeys.menuOpenRemote],
      'Open Remote Storage',
    );
    expect(
      translations['id']![LocaleKeys.menuOpenRemote],
      'Buka Penyimpanan Jarak Jauh',
    );
    expect(
      translations['id']![LocaleKeys.remotePort],
      'Port',
    );
    expect(
      translations['en_US']![LocaleKeys.menuOpenDigitalTv],
      'Open Digital TV (DVB)',
    );
    expect(
      translations['id']![LocaleKeys.menuOpenDigitalTv],
      'Buka TV Digital (DVB)',
    );
    expect(
      translations['en_US']![LocaleKeys.kbdBrowserWindow],
      'Browser Window',
    );
    expect(
      translations['en_US']![LocaleKeys.kbdAddCurrentItemToFavorites],
      'Add Current Item to Favorites',
    );
    expect(
      translations['id']![LocaleKeys.kbdAddCurrentFolderToFavorites],
      'Tambahkan Folder Saat Ini ke Favorit',
    );
    expect(
      translations['id']![LocaleKeys.kbdBrowserWindow],
      'Jendela Browser',
    );
    expect(
      translations['en_US']![LocaleKeys.kbdScreenCaptureSettings],
      'Screen Capture Settings',
    );
    expect(
      translations['id']![LocaleKeys.kbdScreenCaptureSettings],
      'Pengaturan Tangkapan Layar',
    );
    expect(
      translations['id']![LocaleKeys.menuBrowserWindow],
      'Jendela Browser',
    );
    expect(
      translations['id']![LocaleKeys.menuScreenCaptureSettings],
      'Pengaturan Tangkapan Layar',
    );
    expect(
      translations['en_US']![LocaleKeys.menuSelectCaptureArea1],
      'Set Capture 1 Area...',
    );
    expect(
      translations['id']![LocaleKeys.menuCapturePipArea2],
      'PIP Layar Utama: Area Tangkapan 2',
    );
    expect(
      translations['en_US']![LocaleKeys.kbdCapturePipArea1],
      'Set PIP Primary to Capture Area 1',
    );
    expect(
      translations['id']![LocaleKeys.kbdCapturePipArea2],
      'Atur Area Tangkapan 2 sebagai Utama PIP',
    );
    expect(
      translations['en_US']![LocaleKeys.menuOpenIptv],
      'Open IPTV',
    );
    expect(
      translations['id']![LocaleKeys.menuOpenIptv],
      'Buka IPTV',
    );
    expect(
      translations['en_US']![LocaleKeys.menuOpenDvdIso],
      'Open DVD ISO...',
    );
    expect(
      translations['id']![LocaleKeys.menuOpenBluRayIso],
      'Buka ISO Blu-ray...',
    );
  });
}
