import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:rein_player/common/widgets/rp_snackbar.dart';
import 'package:rein_player/utils/constants/rp_keys.dart';
import 'package:rein_player/utils/local_storage/rp_local_storage.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';
import 'package:rein_player/utils/localization/tr_args.dart';

class KeyboardPreferencesController extends GetxController {
  static KeyboardPreferencesController get to => Get.find();

  final storage = RpLocalStorage();

  final RxMap<String, LogicalKeyboardKey> keyBindings =
      <String, LogicalKeyboardKey>{}.obs;

  final RxBool shortcutsEnabled = true.obs;

  // Default keyboard bindings
  static const Map<String, LogicalKeyboardKey> defaultBindings = {
    'play_pause': LogicalKeyboardKey.space,
    'toggle_fullscreen': LogicalKeyboardKey.escape,
    'toggle_maximize_window': LogicalKeyboardKey.enter,
    'seek_backward': LogicalKeyboardKey.arrowLeft,
    'seek_forward': LogicalKeyboardKey.arrowRight,
    'big_seek_backward': LogicalKeyboardKey.arrowLeft, // With Shift
    'big_seek_forward': LogicalKeyboardKey.arrowRight, // With Shift
    'volume_up': LogicalKeyboardKey.arrowUp,
    'volume_down': LogicalKeyboardKey.arrowDown,
    'toggle_mute': LogicalKeyboardKey.keyM,
    'toggle_subtitle': LogicalKeyboardKey.keyH,
    'toggle_playlist': LogicalKeyboardKey.keyP, // With Ctrl
    'toggle_developer_log': LogicalKeyboardKey.keyD, // With Ctrl
    'toggle_keyboard_bindings': LogicalKeyboardKey.keyK, // With Ctrl
    'decrease_speed': LogicalKeyboardKey.keyX,
    'increase_speed': LogicalKeyboardKey.keyC,
    'next_track': LogicalKeyboardKey.pageDown,
    'previous_track': LogicalKeyboardKey.pageUp,
    'delete_and_skip': LogicalKeyboardKey.delete, // With Shift
    'shuffle_playlist': LogicalKeyboardKey.keyS,
    'add_bookmark': LogicalKeyboardKey.keyB, // With Ctrl
    'next_bookmark': LogicalKeyboardKey.keyB,
    'previous_bookmark': LogicalKeyboardKey.keyB, // With Shift
    'toggle_bookmark_list': LogicalKeyboardKey.keyB, // With Ctrl+Shift
    'add_ab_loop_segment': LogicalKeyboardKey.keyL, // With Ctrl
    'toggle_ab_loop_overlay': LogicalKeyboardKey.keyL,
    'toggle_ab_loop_playback': LogicalKeyboardKey.keyL, // With Ctrl+Shift
    'previous_ab_loop_segment': LogicalKeyboardKey.bracketLeft,
    'next_ab_loop_segment': LogicalKeyboardKey.bracketRight,
    'export_ab_loops': LogicalKeyboardKey.keyE, // With Ctrl+Shift
    'open_file': LogicalKeyboardKey.keyO, // With Ctrl
    'add_current_item_to_favorites': LogicalKeyboardKey.insert, // With Alt
    'add_current_folder_to_favorites': LogicalKeyboardKey.insert, // With Ctrl
    'open_url': LogicalKeyboardKey.keyU, // With Ctrl
    'open_folder': LogicalKeyboardKey.f2,
    'open_remote': LogicalKeyboardKey.f12, // With Alt
    'open_clipboard': LogicalKeyboardKey.keyV, // With Ctrl
    'reopen_current_item': LogicalKeyboardKey.keyY, // With Ctrl
    'load_subtitle': LogicalKeyboardKey.keyO, // With Alt
    'reload_subtitle': LogicalKeyboardKey.keyY, // With Ctrl+Alt
    'open_screen_capture': LogicalKeyboardKey.keyS, // With Ctrl
    'open_browser_window': LogicalKeyboardKey.f9,
    'open_screen_capture_settings': LogicalKeyboardKey.f5, // With Ctrl+Alt
    'select_capture_area1': LogicalKeyboardKey.f1, // With Ctrl+Alt
    'select_capture_area2': LogicalKeyboardKey.f2, // With Ctrl+Alt
    'capture_pip_area1': LogicalKeyboardKey.f3, // With Ctrl+Alt
    'capture_pip_area2': LogicalKeyboardKey.f4, // With Ctrl+Alt
    'default_open_action': LogicalKeyboardKey.f12,
    'open_video_device': LogicalKeyboardKey.keyJ, // With Ctrl
    'open_analog_tv': LogicalKeyboardKey.keyW, // With Ctrl
    'open_dvb': LogicalKeyboardKey.keyK, // With Ctrl
    'open_bluray': LogicalKeyboardKey.keyD, // With Ctrl+Alt
  };

  // Action descriptions for UI
  static Map<String, String> get actionDescriptions => {
        'play_pause': LocaleKeys.kbdPlayPause.tr,
        'toggle_fullscreen': LocaleKeys.kbdEnterFullscreen.tr,
        'toggle_maximize_window': LocaleKeys.kbdToggleMaximize.tr,
        'seek_backward': LocaleKeys.kbdSeekBackward.tr,
        'seek_forward': LocaleKeys.kbdSeekForward.tr,
        'big_seek_backward': LocaleKeys.kbdBigSeekBackward.tr,
        'big_seek_forward': LocaleKeys.kbdBigSeekForward.tr,
        'volume_up': LocaleKeys.kbdVolumeUp.tr,
        'volume_down': LocaleKeys.kbdVolumeDown.tr,
        'toggle_mute': LocaleKeys.kbdToggleMute.tr,
        'toggle_subtitle': LocaleKeys.kbdToggleSubtitles.tr,
        'exit_fullscreen': LocaleKeys.kbdExitFullscreen.tr,
        'toggle_playlist': LocaleKeys.kbdTogglePlaylist.tr,
        'toggle_developer_log': LocaleKeys.kbdToggleDeveloperLog.tr,
        'toggle_keyboard_bindings': LocaleKeys.kbdToggleKeyboardBindings.tr,
        'decrease_speed': LocaleKeys.kbdDecreaseSpeed.tr,
        'increase_speed': LocaleKeys.kbdIncreaseSpeed.tr,
        'next_track': LocaleKeys.kbdNextTrack.tr,
        'previous_track': LocaleKeys.kbdPreviousTrack.tr,
        'delete_and_skip': LocaleKeys.kbdDeleteAndSkip.tr,
        'shuffle_playlist': LocaleKeys.kbdShufflePlaylist.tr,
        'add_bookmark': LocaleKeys.kbdAddBookmark.tr,
        'next_bookmark': LocaleKeys.kbdNextBookmark.tr,
        'previous_bookmark': LocaleKeys.kbdPreviousBookmark.tr,
        'toggle_bookmark_list': LocaleKeys.kbdToggleBookmarkList.tr,
        'add_ab_loop_segment': LocaleKeys.kbdAddAbLoopSegment.tr,
        'toggle_ab_loop_overlay': LocaleKeys.kbdToggleAbLoopOverlay.tr,
        'toggle_ab_loop_playback': LocaleKeys.kbdToggleAbLoopPlayback.tr,
        'previous_ab_loop_segment': LocaleKeys.kbdPreviousAbLoopSegment.tr,
        'next_ab_loop_segment': LocaleKeys.kbdNextAbLoopSegment.tr,
        'export_ab_loops': LocaleKeys.kbdExportAbLoops.tr,
        'open_file': LocaleKeys.kbdOpenFile.tr,
        'add_current_item_to_favorites':
            LocaleKeys.kbdAddCurrentItemToFavorites.tr,
        'add_current_folder_to_favorites':
            LocaleKeys.kbdAddCurrentFolderToFavorites.tr,
        'open_url': LocaleKeys.kbdOpenUrl.tr,
        'open_folder': LocaleKeys.kbdOpenFolder.tr,
        'open_remote': LocaleKeys.kbdOpenRemote.tr,
        'open_clipboard': LocaleKeys.kbdOpenClipboard.tr,
        'reopen_current_item': LocaleKeys.kbdReopenCurrentItem.tr,
        'load_subtitle': LocaleKeys.kbdLoadSubtitle.tr,
        'reload_subtitle': LocaleKeys.kbdReloadSubtitle.tr,
        'open_screen_capture': LocaleKeys.kbdOpenScreenCapture.tr,
        'open_browser_window': LocaleKeys.kbdBrowserWindow.tr,
        'open_screen_capture_settings': LocaleKeys.kbdScreenCaptureSettings.tr,
        'select_capture_area1': LocaleKeys.kbdSelectCaptureArea1.tr,
        'select_capture_area2': LocaleKeys.kbdSelectCaptureArea2.tr,
        'capture_pip_area1': LocaleKeys.kbdCapturePipArea1.tr,
        'capture_pip_area2': LocaleKeys.kbdCapturePipArea2.tr,
        'default_open_action': LocaleKeys.kbdDefaultOpenAction.tr,
        'open_video_device': LocaleKeys.kbdOpenVideoDevice.tr,
        'open_analog_tv': LocaleKeys.kbdOpenAnalogTv.tr,
        'open_dvb': LocaleKeys.kbdOpenDigitalTv.tr,
        'open_bluray': LocaleKeys.kbdOpenBluRay.tr,
      };

  @override
  void onInit() {
    super.onInit();
    loadKeyBindings();
  }

  Future<void> loadKeyBindings() async {
    try {
      final savedBindings =
          storage.readData<Map>(RpKeysConstants.keyboardBindingsKey);

      // Load shortcuts enabled state
      final savedEnabled =
          storage.readData<bool>(RpKeysConstants.keyboardShortcutsEnabledKey);
      shortcutsEnabled.value = savedEnabled ?? true;

      if (savedBindings != null) {
        // Convert saved data back to LogicalKeyboardKey objects
        for (String action in defaultBindings.keys) {
          final keyCode = savedBindings[action];
          if (keyCode != null) {
            final key = LogicalKeyboardKey.findKeyByKeyId(keyCode);
            if (key != null) {
              keyBindings[action] = key;
            } else {
              keyBindings[action] = defaultBindings[action]!;
            }
          } else {
            keyBindings[action] = defaultBindings[action]!;
          }
        }
      } else {
        keyBindings.addAll(defaultBindings);
      }
      update();
    } catch (e) {
      keyBindings.addAll(defaultBindings);
      update();
    }
  }

  Future<void> saveKeyBindings() async {
    try {
      final Map<String, int> saveData = {};
      for (String action in keyBindings.keys) {
        saveData[action] = keyBindings[action]!.keyId;
      }
      await storage.saveData(RpKeysConstants.keyboardBindingsKey, saveData);
    } catch (e) {
      // do nothing
    }
  }

  Future<void> updateKeyBinding(String action, LogicalKeyboardKey key) async {
    final existingAction = getActionForKey(key);
    if (existingAction != null && existingAction != action) {
      // Swap the keys
      final oldKey = keyBindings[action];
      if (oldKey != null) {
        keyBindings[action] = key;
        keyBindings[existingAction] = oldKey;

        update();

        RpSnackbar.info(
          title: LocaleKeys.snackKeyBindingUpdated.tr,
          message: LocaleKeys.snackSwappedKeys.trArgsFmt([
            actionDescriptions[action] ?? '',
            actionDescriptions[existingAction] ?? '',
          ]),
        );
      }
    } else {
      keyBindings[action] = key;

      update();

      RpSnackbar.success(
        title: LocaleKeys.snackKeyBindingUpdated.tr,
        message: LocaleKeys.snackKeyAssignedTo.trArgsFmt([
          actionDescriptions[action] ?? '',
          getKeyDisplayName(key),
        ]),
      );
    }

    await saveKeyBindings();
  }

  String? getActionForKey(LogicalKeyboardKey key) {
    for (String action in keyBindings.keys) {
      if (keyBindings[action] == key) {
        return action;
      }
    }
    return null;
  }

  Future<void> resetToDefaults() async {
    keyBindings.clear();
    keyBindings.addAll(defaultBindings);

    update();

    await saveKeyBindings();

    RpSnackbar.success(
      title: LocaleKeys.snackResetComplete.tr,
      message: LocaleKeys.snackResetCompleteMsg.tr,
    );
  }

  String getKeyDisplayName(LogicalKeyboardKey key) {
    // Handle special keys
    if (key == LogicalKeyboardKey.space) return 'Space';
    if (key == LogicalKeyboardKey.enter) return 'Enter';
    if (key == LogicalKeyboardKey.escape) return 'Escape';
    if (key == LogicalKeyboardKey.arrowUp) return 'Arrow Up';
    if (key == LogicalKeyboardKey.arrowDown) return 'Arrow Down';
    if (key == LogicalKeyboardKey.arrowLeft) return 'Arrow Left';
    if (key == LogicalKeyboardKey.arrowRight) return 'Arrow Right';
    if (key == LogicalKeyboardKey.pageUp) return 'Page Up';
    if (key == LogicalKeyboardKey.pageDown) return 'Page Down';

    // Handle bracket keys
    if (key == LogicalKeyboardKey.bracketLeft) return '[';
    if (key == LogicalKeyboardKey.bracketRight) return ']';
    if (key == LogicalKeyboardKey.delete) return 'Delete';

    // Handle letter keys
    if (key.keyLabel.length == 1) {
      return key.keyLabel.toUpperCase();
    }

    return key.keyLabel;
  }

  LogicalKeyboardKey? getKeyForAction(String action) {
    return keyBindings[action];
  }

  Future<void> toggleShortcuts(bool enabled) async {
    shortcutsEnabled.value = enabled;
    await storage.saveData(
        RpKeysConstants.keyboardShortcutsEnabledKey, enabled);
    update();
  }
}
